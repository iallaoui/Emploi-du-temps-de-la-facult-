create or replace function public.can_read_timetable_session(p_session uuid)
returns boolean language sql stable security definer set search_path = '' as $$
  select public.has_app_role('generator')
    or exists (
      select 1
      from public.timetable_sessions s
      join public.demo_professors p on p.code = s.professor_code
      where s.id = p_session
        and public.has_app_role('professor')
        and p.email = (auth.jwt() ->> 'email')
    )
    or exists (
      select 1
      from public.timetable_sessions s
      join public.demo_students st
        on st.program_code = any(s.program_codes)
       and st.semester_number = s.semester_number
       and (s.group_code is null or st.group_code = s.group_code)
      where s.id = p_session
        and public.has_app_role('student')
        and st.email = (auth.jwt() ->> 'email')
        and st.active
    );
$$;

grant execute on function public.can_read_timetable_session(uuid) to authenticated;
