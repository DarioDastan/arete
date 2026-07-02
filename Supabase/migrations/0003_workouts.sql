-- 0003_workouts.sql
-- Workout templates + their exercises. A template persists; each performance
-- logs a session against it (sessions come in a later migration). Editing a
-- template keeps its id so already-logged sessions stay linked.

create table if not exists public.workout_templates (
    id          uuid primary key default gen_random_uuid(),
    user_id     uuid not null references auth.users (id) on delete cascade,
    name        text not null,
    position    int not null default 0,   -- 0-based per-user display order
    created_at  timestamptz not null default now()
);

create index if not exists workout_templates_user_idx
    on public.workout_templates (user_id);

alter table public.workout_templates enable row level security;

drop policy if exists "workout_templates_own" on public.workout_templates;
create policy "workout_templates_own" on public.workout_templates
    for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- Exercise snapshot inside a template (name/type/muscle copied so the template
-- is self-contained even if a custom exercise is later renamed/deleted).
create table if not exists public.template_exercises (
    id           uuid primary key default gen_random_uuid(),
    template_id  uuid not null references public.workout_templates (id) on delete cascade,
    name         text not null,
    type         text not null,
    muscle       text not null,
    order_index  int not null default 0
);

create index if not exists template_exercises_template_idx
    on public.template_exercises (template_id);

alter table public.template_exercises enable row level security;

-- Access is gated through the parent template's ownership.
drop policy if exists "template_exercises_own" on public.template_exercises;
create policy "template_exercises_own" on public.template_exercises
    for all
    using (exists (
        select 1 from public.workout_templates t
        where t.id = template_id and t.user_id = auth.uid()
    ))
    with check (exists (
        select 1 from public.workout_templates t
        where t.id = template_id and t.user_id = auth.uid()
    ));
