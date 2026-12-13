create or replace function public.replace_generated_plannings(
  p_odd_name text,
  p_odd_sessions jsonb,
  p_even_name text,
  p_even_sessions jsonb
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  odd_id uuid;
  even_id uuid;
begin
  if not public.has_app_role('generator') then
    raise exception 'Seul le gestionnaire peut publier un planning.';
  end if;
  if jsonb_array_length(p_odd_sessions) = 0 or jsonb_array_length(p_even_sessions) = 0 then
    raise exception 'Les deux périodes doivent contenir des séances.';
  end if;

  delete from public.timetables where created_by = auth.uid();

  insert into public.timetables(name, created_by)
  values (p_odd_name, auth.uid()) returning id into odd_id;
  insert into public.timetable_sessions (
    timetable_id, program_codes, semester_number, group_code, module_code,
    module_title, professor_code, room_code, kind, weekday, starts_at, ends_at
  )
  select odd_id, program_codes, semester_number, group_code, module_code,
    module_title, professor_code, room_code, kind, weekday, starts_at, ends_at
  from jsonb_populate_recordset(null::public.timetable_sessions, p_odd_sessions);

  insert into public.timetables(name, created_by)
  values (p_even_name, auth.uid()) returning id into even_id;
  insert into public.timetable_sessions (
    timetable_id, program_codes, semester_number, group_code, module_code,
    module_title, professor_code, room_code, kind, weekday, starts_at, ends_at
  )
  select even_id, program_codes, semester_number, group_code, module_code,
    module_title, professor_code, room_code, kind, weekday, starts_at, ends_at
  from jsonb_populate_recordset(null::public.timetable_sessions, p_even_sessions);
end;
$$;

revoke execute on function public.replace_generated_plannings(text, jsonb, text, jsonb) from public, anon;
grant execute on function public.replace_generated_plannings(text, jsonb, text, jsonb) to authenticated;
