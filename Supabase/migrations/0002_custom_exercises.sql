-- 0002_custom_exercises.sql
-- Per-user custom exercises, merged on top of the built-in library at runtime.
-- `muscle` is a comma-separated list (primary first), matching the built-ins;
-- `type` stores the ExerciseType raw value (weightReps / bodyweight / time).

create table if not exists public.custom_exercises (
    id          uuid primary key default gen_random_uuid(),
    user_id     uuid not null references auth.users (id) on delete cascade,
    name        text not null,
    type        text not null,
    muscle      text not null,
    created_at  timestamptz not null default now()
);

-- One exercise name per user (case-insensitive).
create unique index if not exists custom_exercises_user_name_idx
    on public.custom_exercises (user_id, lower(name));

create index if not exists custom_exercises_user_idx
    on public.custom_exercises (user_id);

alter table public.custom_exercises enable row level security;

drop policy if exists "custom_exercises_select_own" on public.custom_exercises;
create policy "custom_exercises_select_own" on public.custom_exercises
    for select using (auth.uid() = user_id);

drop policy if exists "custom_exercises_insert_own" on public.custom_exercises;
create policy "custom_exercises_insert_own" on public.custom_exercises
    for insert with check (auth.uid() = user_id);

drop policy if exists "custom_exercises_update_own" on public.custom_exercises;
create policy "custom_exercises_update_own" on public.custom_exercises
    for update using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists "custom_exercises_delete_own" on public.custom_exercises;
create policy "custom_exercises_delete_own" on public.custom_exercises
    for delete using (auth.uid() = user_id);
