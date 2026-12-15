-- Identité du service principal et accès par rôle.

CREATE FUNCTION public.has_app_role(p_role text) RETURNS boolean
    LANGUAGE sql STABLE
    SET search_path TO ''
    AS $$
  select
    (auth.jwt() -> 'app_metadata' ->> 'role') = p_role
    or (p_role = 'generator' and (auth.jwt() ->> 'email') = 'admin@faculte.demo')
    or (p_role = 'professor' and (auth.jwt() ->> 'email') like 'enseignant%@faculte.demo')
    or (p_role = 'student' and (auth.jwt() ->> 'email') like '%@etudiant.faculte.demo');
$$;
GRANT EXECUTE ON FUNCTION public.has_app_role(p_role text) TO authenticated;

CREATE FUNCTION public.resolve_current_identity() RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare
  current_email text := lower(auth.jwt() ->> 'email');
  student_row record;
  professor_row record;
begin
  if current_email = 'admin@faculte.demo' or (auth.jwt() -> 'app_metadata' ->> 'role') = 'generator' then
    return jsonb_build_object('role', 'generator', 'account_id', 'demo-admin', 'name', 'Administration', 'group_code', null);
  end if;
  select code, name into professor_row from public.demo_professors where lower(email) = current_email;
  if found then
    return jsonb_build_object('role', 'professor', 'account_id', professor_row.code, 'name', professor_row.name, 'group_code', null);
  end if;
  select apogee, group_code, semester_number, study_year into student_row
  from public.demo_students where lower(email) = current_email and active;
  if found then
    return jsonb_build_object('role', 'student', 'account_id', student_row.apogee,
      'name', 'Étudiant ' || student_row.apogee, 'group_code', student_row.group_code,
      'semester_number', student_row.semester_number, 'study_year', student_row.study_year);
  end if;
  return null;
end;
$$;
REVOKE ALL ON FUNCTION public.resolve_current_identity() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.resolve_current_identity() TO authenticated;

CREATE FUNCTION public.subservice_session_owner(p_session uuid) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
  select exists (
    select 1 from public.timetable_sessions s
    join public.timetables t on t.id = s.timetable_id
    where s.id = p_session and t.created_by = (select auth.uid())
  );
$$;
REVOKE ALL ON FUNCTION public.subservice_session_owner(p_session uuid) FROM PUBLIC;

CREATE FUNCTION public.can_modify_timetable_session(p_session uuid) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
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
GRANT EXECUTE ON FUNCTION public.can_modify_timetable_session(p_session uuid) TO authenticated;

CREATE FUNCTION public.can_read_timetable_session(p_session uuid) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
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
GRANT EXECUTE ON FUNCTION public.can_read_timetable_session(p_session uuid) TO authenticated;

CREATE FUNCTION public.can_read_timetable_notification(p_notification uuid) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select exists (
    select 1
    from public.timetable_notifications n
    join public.timetable_sessions s on s.id = n.timetable_session_id
    join public.demo_students st on st.group_code = s.group_code
    where n.id = p_notification
      and st.email = (auth.jwt() ->> 'email')
      and st.active
      and public.has_app_role('student')
      and n.audience in ('students', 'all')
  )
  or exists (
    select 1 from public.timetable_notifications n
    where n.id = p_notification
      and n.audience = 'all'
      and public.has_app_role('generator')
  );
$$;
GRANT EXECUTE ON FUNCTION public.can_read_timetable_notification(p_notification uuid) TO authenticated;

GRANT SELECT,INSERT ON TABLE public.timetable_session_changes TO authenticated;
GRANT UPDATE(status, reviewed_by, reviewed_at, weekday)
  ON public.timetable_session_changes TO authenticated;
GRANT SELECT,
  INSERT(timetable_id, program_codes, group_code, module_code, professor_code,
         room_code, kind, weekday, starts_at, ends_at, semester_number, module_title),
  UPDATE(professor_code, room_code, weekday, starts_at, ends_at, status)
  ON public.timetable_sessions TO authenticated;
GRANT SELECT ON TABLE public.demo_professors TO authenticated;
GRANT SELECT ON TABLE public.demo_students TO authenticated;
GRANT SELECT(study_year) ON TABLE public.demo_students TO authenticated;
GRANT SELECT ON TABLE public.module_teaching_assignments TO authenticated;
GRANT SELECT ON TABLE public.program_semesters TO authenticated;
GRANT SELECT ON TABLE public.programs TO authenticated;
GRANT SELECT ON TABLE public.rooms TO authenticated;
GRANT SELECT ON TABLE public.semester_modules TO authenticated;
GRANT SELECT ON TABLE public.timetable_notification_reads TO authenticated;
GRANT INSERT(notification_id) ON TABLE public.timetable_notification_reads TO authenticated;
GRANT SELECT ON TABLE public.timetable_notifications TO authenticated;
GRANT SELECT ON TABLE public.timetables TO authenticated;
GRANT INSERT(name) ON TABLE public.timetables TO authenticated;

CREATE POLICY "Authenticated users read demo professors" ON public.demo_professors FOR SELECT TO authenticated
  USING (true);

CREATE POLICY "Authenticated users read demo student context" ON public.demo_students FOR SELECT TO authenticated
  USING (active);

CREATE POLICY "Authenticated users read modules" ON public.semester_modules FOR SELECT TO authenticated
  USING (true);

CREATE POLICY "Authenticated users read programs" ON public.programs FOR SELECT TO authenticated
  USING (true);

CREATE POLICY "Authenticated users read rooms" ON public.rooms FOR SELECT TO authenticated
  USING (true);

CREATE POLICY "Authenticated users read semesters" ON public.program_semesters FOR SELECT TO authenticated
  USING (true);

CREATE POLICY "Authenticated users read teaching assignments" ON public.module_teaching_assignments FOR SELECT TO authenticated
  USING (true);

CREATE POLICY "Only generators create timetables" ON public.timetables FOR INSERT TO authenticated
  WITH CHECK (public.has_app_role('generator') AND created_by = (SELECT auth.uid()));

CREATE POLICY "Only generators insert timetable sessions" ON public.timetable_sessions FOR INSERT TO authenticated
  WITH CHECK (public.has_app_role('generator') AND EXISTS (
    SELECT 1 FROM public.timetables t
    WHERE t.id = timetable_sessions.timetable_id AND t.created_by = (SELECT auth.uid())
  ));

CREATE POLICY "Only generators update timetable sessions" ON public.timetable_sessions FOR UPDATE TO authenticated
  USING (public.has_app_role('generator')) WITH CHECK (public.has_app_role('generator'));

CREATE POLICY "Permitted users create timetable changes" ON public.timetable_session_changes FOR INSERT TO authenticated
  WITH CHECK (public.can_modify_timetable_session(timetable_session_id) AND created_by = (SELECT auth.uid()));

CREATE POLICY "Users read only permitted timetable sessions" ON public.timetable_sessions FOR SELECT TO authenticated
  USING (public.can_read_timetable_session(id));

CREATE POLICY "Users read only permitted timetables" ON public.timetables FOR SELECT TO authenticated
  USING (public.has_app_role('generator') OR EXISTS (
    SELECT 1 FROM public.timetable_sessions s
    WHERE s.timetable_id = timetables.id AND public.can_read_timetable_session(s.id)
  ));

CREATE POLICY "Users read permitted timetable changes" ON public.timetable_session_changes FOR SELECT TO authenticated
  USING (public.can_read_timetable_session(timetable_session_id));

CREATE POLICY "Users read targeted timetable notifications" ON public.timetable_notifications FOR SELECT TO authenticated
  USING (
    (audience IN ('students', 'all') AND public.can_read_timetable_session(timetable_session_id))
    OR (audience = 'admin' AND public.has_app_role('generator'))
  );

CREATE POLICY acknowledge_visible_notifications ON public.timetable_notification_reads FOR INSERT TO authenticated
  WITH CHECK (user_id = (SELECT auth.uid()) AND EXISTS (
    SELECT 1 FROM public.timetable_notifications n
    WHERE n.id = timetable_notification_reads.notification_id AND n.audience IN ('students', 'all')
  ));

CREATE POLICY read_own_receipts ON public.timetable_notification_reads FOR SELECT TO authenticated
  USING (user_id = (SELECT auth.uid()));
