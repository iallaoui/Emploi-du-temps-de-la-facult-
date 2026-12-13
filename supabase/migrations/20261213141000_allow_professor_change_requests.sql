create or replace function public.can_modify_timetable_session(p_session uuid)
returns boolean language sql stable security definer set search_path = '' as $$
  select public.has_app_role('generator')
    or exists (
      select 1
      from public.timetable_sessions s
      join public.demo_professors p on p.code = s.professor_code
      where s.id = p_session
        and public.has_app_role('professor')
        and p.email = (auth.jwt() ->> 'email')
    );
$$;

drop policy if exists "Generators create timetable changes" on public.timetable_session_changes;
create policy "Permitted users create timetable changes"
  on public.timetable_session_changes for insert to authenticated
  with check (
    public.can_modify_timetable_session(timetable_session_id)
    and created_by = (select auth.uid())
  );

grant execute on function public.can_modify_timetable_session(uuid) to authenticated;
