-- 0001_profiles.sql
-- User profiles. Username is collected once after first sign-in (username gate),
-- unique and case-insensitive. Bio/avatar are optional (set later).

create table if not exists public.profiles (
    id          uuid primary key references auth.users (id) on delete cascade,
    username    text not null,
    bio         text,
    avatar_url  text,
    created_at  timestamptz not null default now()
);

-- Case-insensitive uniqueness on username.
create unique index if not exists profiles_username_lower_idx
    on public.profiles (lower(username));

alter table public.profiles enable row level security;

-- A user can only read/write their OWN profile row here. (Friend-visibility of
-- other users' profiles gets added with the social feature, scoped to accepted
-- friends only.)
drop policy if exists "profiles_select_own" on public.profiles;
create policy "profiles_select_own" on public.profiles
    for select using (auth.uid() = id);

drop policy if exists "profiles_insert_own" on public.profiles;
create policy "profiles_insert_own" on public.profiles
    for insert with check (auth.uid() = id);

drop policy if exists "profiles_update_own" on public.profiles;
create policy "profiles_update_own" on public.profiles
    for update using (auth.uid() = id) with check (auth.uid() = id);
