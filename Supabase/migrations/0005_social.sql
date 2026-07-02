-- 0005_social.sql
-- Social layer: friends, feed (likes + comments), photos, and moderation.
--
-- Data-scoping rule (hard-won): the friend-read policies below let accepted
-- friends SELECT each other's SHARED sessions FOR THE FEED ONLY. Every
-- progress/stats read in the app must STILL filter by the current user_id in
-- the app layer, or a friend's data leaks into your own progress.

-- ---------------------------------------------------------------------------
-- Profile enrichment: bio + avatar (the Profile model already expects these).
-- ---------------------------------------------------------------------------
alter table public.profiles add column if not exists bio        text;
alter table public.profiles add column if not exists avatar_url text;

-- ---------------------------------------------------------------------------
-- Sessions: a photo attached to a posted session.
-- ---------------------------------------------------------------------------
alter table public.sessions add column if not exists photo_url text;

-- ---------------------------------------------------------------------------
-- Friendships: one row per pair, requester -> addressee, status request/accepted.
-- Uniqueness on the unordered pair is enforced by an expression index below.
-- ---------------------------------------------------------------------------
create table if not exists public.friendships (
    id           uuid primary key default gen_random_uuid(),
    requester_id uuid not null references auth.users (id) on delete cascade,
    addressee_id uuid not null references auth.users (id) on delete cascade,
    status       text not null default 'pending'
                 check (status in ('pending', 'accepted')),
    created_at   timestamptz not null default now(),
    check (requester_id <> addressee_id)
);

-- One friendship per unordered pair (least/greatest makes direction irrelevant).
create unique index if not exists friendships_pair_idx
    on public.friendships (least(requester_id, addressee_id),
                           greatest(requester_id, addressee_id));

alter table public.friendships enable row level security;

-- Either party can see the row; only the addressee can accept; either can delete.
drop policy if exists "friendships_read" on public.friendships;
create policy "friendships_read" on public.friendships
    for select using (auth.uid() in (requester_id, addressee_id));

drop policy if exists "friendships_insert" on public.friendships;
create policy "friendships_insert" on public.friendships
    for insert with check (auth.uid() = requester_id);

drop policy if exists "friendships_update" on public.friendships;
create policy "friendships_update" on public.friendships
    for update using (auth.uid() = addressee_id);

drop policy if exists "friendships_delete" on public.friendships;
create policy "friendships_delete" on public.friendships
    for delete using (auth.uid() in (requester_id, addressee_id));

-- Are two users accepted friends? SECURITY DEFINER so RLS policies can call it
-- without recursing into friendships' own policies.
create or replace function public.are_friends(a uuid, b uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
    select exists (
        select 1 from public.friendships f
        where f.status = 'accepted'
          and ((f.requester_id = a and f.addressee_id = b)
            or (f.requester_id = b and f.addressee_id = a))
    );
$$;

-- ---------------------------------------------------------------------------
-- Blocks: app-side filtering of feed + search. Write-only from the blocker.
-- ---------------------------------------------------------------------------
create table if not exists public.user_blocks (
    blocker_id uuid not null references auth.users (id) on delete cascade,
    blocked_id uuid not null references auth.users (id) on delete cascade,
    created_at timestamptz not null default now(),
    primary key (blocker_id, blocked_id),
    check (blocker_id <> blocked_id)
);

alter table public.user_blocks enable row level security;

drop policy if exists "blocks_own" on public.user_blocks;
create policy "blocks_own" on public.user_blocks
    for all using (auth.uid() = blocker_id) with check (auth.uid() = blocker_id);

-- ---------------------------------------------------------------------------
-- Reports: write-only moderation log, triaged in the dashboard.
-- ---------------------------------------------------------------------------
create table if not exists public.content_reports (
    id           uuid primary key default gen_random_uuid(),
    reporter_id  uuid not null references auth.users (id) on delete cascade,
    session_id   uuid references public.sessions (id) on delete cascade,
    reported_user uuid references auth.users (id) on delete set null,
    reason       text,
    created_at   timestamptz not null default now()
);

alter table public.content_reports enable row level security;

-- The reporter may only INSERT their own reports; nobody reads via the client.
drop policy if exists "reports_insert" on public.content_reports;
create policy "reports_insert" on public.content_reports
    for insert with check (auth.uid() = reporter_id);

-- ---------------------------------------------------------------------------
-- Likes.
-- ---------------------------------------------------------------------------
create table if not exists public.session_likes (
    session_id uuid not null references public.sessions (id) on delete cascade,
    user_id    uuid not null references auth.users (id) on delete cascade,
    created_at timestamptz not null default now(),
    primary key (session_id, user_id)
);

alter table public.session_likes enable row level security;

-- You can read/like a session you can see (your own or a friend's shared one);
-- you can only remove your own like.
drop policy if exists "likes_read" on public.session_likes;
create policy "likes_read" on public.session_likes
    for select using (exists (
        select 1 from public.sessions s
        where s.id = session_id
          and (s.user_id = auth.uid()
            or (s.shared and public.are_friends(auth.uid(), s.user_id)))
    ));

drop policy if exists "likes_insert" on public.session_likes;
create policy "likes_insert" on public.session_likes
    for insert with check (auth.uid() = user_id and exists (
        select 1 from public.sessions s
        where s.id = session_id
          and (s.user_id = auth.uid()
            or (s.shared and public.are_friends(auth.uid(), s.user_id)))
    ));

drop policy if exists "likes_delete" on public.session_likes;
create policy "likes_delete" on public.session_likes
    for delete using (auth.uid() = user_id);

-- ---------------------------------------------------------------------------
-- Comments.
-- ---------------------------------------------------------------------------
create table if not exists public.session_comments (
    id         uuid primary key default gen_random_uuid(),
    session_id uuid not null references public.sessions (id) on delete cascade,
    user_id    uuid not null references auth.users (id) on delete cascade,
    body       text not null,
    created_at timestamptz not null default now()
);

create index if not exists session_comments_session_idx
    on public.session_comments (session_id, created_at);

alter table public.session_comments enable row level security;

drop policy if exists "comments_read" on public.session_comments;
create policy "comments_read" on public.session_comments
    for select using (exists (
        select 1 from public.sessions s
        where s.id = session_id
          and (s.user_id = auth.uid()
            or (s.shared and public.are_friends(auth.uid(), s.user_id)))
    ));

drop policy if exists "comments_insert" on public.session_comments;
create policy "comments_insert" on public.session_comments
    for insert with check (auth.uid() = user_id and exists (
        select 1 from public.sessions s
        where s.id = session_id
          and (s.user_id = auth.uid()
            or (s.shared and public.are_friends(auth.uid(), s.user_id)))
    ));

-- Comment author can delete their own; session owner can delete any on theirs.
drop policy if exists "comments_delete" on public.session_comments;
create policy "comments_delete" on public.session_comments
    for delete using (
        auth.uid() = user_id
        or exists (select 1 from public.sessions s
                   where s.id = session_id and s.user_id = auth.uid())
    );

-- ---------------------------------------------------------------------------
-- Friend-read on sessions/session_sets/profiles (feed only). Additive to the
-- existing owner policies from 0004/0001.
-- ---------------------------------------------------------------------------
drop policy if exists "sessions_friend_read" on public.sessions;
create policy "sessions_friend_read" on public.sessions
    for select using (shared and public.are_friends(auth.uid(), user_id));

drop policy if exists "session_sets_friend_read" on public.session_sets;
create policy "session_sets_friend_read" on public.session_sets
    for select using (exists (
        select 1 from public.sessions s
        where s.id = session_id
          and s.shared and public.are_friends(auth.uid(), s.user_id)
    ));

-- Any signed-in user can read profiles (needed for friend search + feed authors).
drop policy if exists "profiles_read_all" on public.profiles;
create policy "profiles_read_all" on public.profiles
    for select using (auth.role() = 'authenticated');

-- ---------------------------------------------------------------------------
-- Storage buckets: public read, own-folder writes ($uid/...).
-- ---------------------------------------------------------------------------
insert into storage.buckets (id, name, public)
values ('avatars', 'avatars', true)
on conflict (id) do nothing;

insert into storage.buckets (id, name, public)
values ('session-photos', 'session-photos', true)
on conflict (id) do nothing;

drop policy if exists "avatars_read" on storage.objects;
create policy "avatars_read" on storage.objects
    for select using (bucket_id = 'avatars');

drop policy if exists "avatars_write" on storage.objects;
create policy "avatars_write" on storage.objects
    for insert with check (
        bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text
    );

drop policy if exists "avatars_update" on storage.objects;
create policy "avatars_update" on storage.objects
    for update using (
        bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text
    );

drop policy if exists "session_photos_read" on storage.objects;
create policy "session_photos_read" on storage.objects
    for select using (bucket_id = 'session-photos');

drop policy if exists "session_photos_write" on storage.objects;
create policy "session_photos_write" on storage.objects
    for insert with check (
        bucket_id = 'session-photos' and (storage.foldername(name))[1] = auth.uid()::text
    );

drop policy if exists "session_photos_update" on storage.objects;
create policy "session_photos_update" on storage.objects
    for update using (
        bucket_id = 'session-photos' and (storage.foldername(name))[1] = auth.uid()::text
    );
