alter table public.timetable_sessions
  add column if not exists semester_number smallint;

alter table public.timetable_sessions
  add constraint timetable_sessions_semester_check
  check (semester_number between 1 and 6);

create or replace function public.create_timetable(p_name text, p_sessions jsonb)
returns uuid language plpgsql security invoker set search_path = '' as $$
declare new_timetable_id uuid;
begin
  if jsonb_typeof(p_sessions) is distinct from 'array' or jsonb_array_length(p_sessions) = 0 then
    raise exception 'Les séances doivent être fournies dans un tableau non vide.';
  end if;
  insert into public.timetables (name) values (p_name) returning id into new_timetable_id;
  insert into public.timetable_sessions (
    timetable_id, program_codes, semester_number, group_code, module_code,
    professor_code, room_code, kind, weekday, starts_at, ends_at
  )
  select new_timetable_id, program_codes, semester_number, group_code, module_code,
    professor_code, room_code, kind, weekday, starts_at, ends_at
  from jsonb_populate_recordset(null::public.timetable_sessions, p_sessions);
  return new_timetable_id;
end;
$$;
