-- 0004_sessions.sql
-- Logged sessions + their sets. A session is logged against a template (kept
-- even if the template is later deleted). Weight is stored canonically in kg.
-- `shared` gates whether it appears in the social feed (default private).

create table if not exists public.sessions (
    id            uuid primary key default gen_random_uuid(),
    user_id       uuid not null references auth.users (id) on delete cascade,
    template_id   uuid references public.workout_templates (id) on delete set null,
    template_name text not null,
    performed_at  timestamptz not null default now(),
    total_volume  double precision not null default 0,  -- canonical kg
    shared        boolean not null default false
);

create index if not exists sessions_user_perf_idx
    on public.sessions (user_id, performed_at desc);

alter table public.sessions enable row level security;

drop policy if exists "sessions_own" on public.sessions;
create policy "sessions_own" on public.sessions
    for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

create table if not exists public.session_sets (
    id               uuid primary key default gen_random_uuid(),
    session_id       uuid not null references public.sessions (id) on delete cascade,
    exercise_name    text not null,
    exercise_type    text not null,
    muscle           text not null,
    set_number       int not null,
    weight_kg        double precision,   -- null for bodyweight / time
    reps             int,                -- null for time
    duration_seconds int,                -- null unless time-based
    order_index      int not null default 0  -- exercise order within the session
);

create index if not exists session_sets_session_idx
    on public.session_sets (session_id);

alter table public.session_sets enable row level security;

drop policy if exists "session_sets_own" on public.session_sets;
create policy "session_sets_own" on public.session_sets
    for all
    using (exists (
        select 1 from public.sessions s
        where s.id = session_id and s.user_id = auth.uid()
    ))
    with check (exists (
        select 1 from public.sessions s
        where s.id = session_id and s.user_id = auth.uid()
    ));
