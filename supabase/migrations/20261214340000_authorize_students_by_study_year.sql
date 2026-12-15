-- A student belongs to an academic year, not to one semester only.
-- Year 1 reads S1 and S2, year 2 reads S3 and S4, year 3 reads S5 and S6.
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
       and st.study_year = ((s.semester_number + 1) / 2)
       and (s.group_code is null or st.group_code = s.group_code)
      where s.id = p_session
        and public.has_app_role('student')
        and st.email = (auth.jwt() ->> 'email')
        and st.active
    );
$$;

grant execute on function public.can_read_timetable_session(uuid) to authenticated;
