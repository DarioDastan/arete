-- 0006: Instagram-style profiles.
-- (1) Accepted friends can VIEW each other's workout templates (read-only).
-- (2) friend_count() so anyone can show a profile's number of friends without
--     exposing the friendships rows themselves.

-- ---------------------------------------------------------------------------
-- Friend read access to workout templates
-- ---------------------------------------------------------------------------

drop policy if exists "templates_friend_read" on public.workout_templates;
create policy "templates_friend_read" on public.workout_templates
    for select using (public.are_friends(auth.uid(), user_id));

drop policy if exists "template_exercises_friend_read" on public.template_exercises;
create policy "template_exercises_friend_read" on public.template_exercises
    for select using (
        exists (
            select 1 from public.workout_templates t
            where t.id = template_id
              and public.are_friends(auth.uid(), t.user_id)
        )
    );

-- ---------------------------------------------------------------------------
-- Friend count (SECURITY DEFINER: counts rows the viewer can't select)
-- ---------------------------------------------------------------------------

create or replace function public.friend_count(u uuid)
returns integer
language sql
stable
security definer
set search_path = public
as $$
    select count(*)::int
    from public.friendships f
    where f.status = 'accepted'
      and (f.requester_id = u or f.addressee_id = u);
$$;
