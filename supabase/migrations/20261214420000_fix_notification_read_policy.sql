-- Use the exact same authorization path as timetable sessions. This keeps
-- notifications visible when a student's group/year is authorized to read
-- the related session, even if the Main Service identity mapping changes.
drop policy if exists "Users read targeted timetable notifications"
  on public.timetable_notifications;
create policy "Users read targeted timetable notifications"
  on public.timetable_notifications for select to authenticated
  using (
    (audience in ('students', 'all')
      and public.can_read_timetable_session(timetable_session_id))
    or (audience = 'admin' and public.has_app_role('generator'))
  );

grant select on public.timetable_notifications to authenticated;
