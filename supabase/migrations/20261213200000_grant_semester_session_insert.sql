grant insert (
  timetable_id, program_codes, semester_number, group_code, module_code,
  professor_code, room_code, kind, weekday, starts_at, ends_at
) on public.timetable_sessions to authenticated;
