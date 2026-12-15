-- Publication des deux périodes et suivi des séances.

CREATE FUNCTION public.create_timetable(p_name text, p_sessions jsonb) RETURNS uuid
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
declare new_timetable_id uuid;
begin
  if jsonb_typeof(p_sessions) is distinct from 'array' or jsonb_array_length(p_sessions) = 0 then
    raise exception 'Les séances doivent être fournies dans un tableau non vide.';
  end if;
  insert into public.timetables (name) values (p_name) returning id into new_timetable_id;
  insert into public.timetable_sessions (
    timetable_id, program_codes, semester_number, group_code, module_code, module_title,
    professor_code, room_code, kind, weekday, starts_at, ends_at
  )
  select new_timetable_id, program_codes, semester_number, group_code, module_code, module_title,
    professor_code, room_code, kind, weekday, starts_at, ends_at
  from jsonb_populate_recordset(null::public.timetable_sessions, p_sessions);
  return new_timetable_id;
end;
$$;
REVOKE ALL ON FUNCTION public.create_timetable(p_name text, p_sessions jsonb) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.create_timetable(p_name text, p_sessions jsonb) TO authenticated;

CREATE FUNCTION public.replace_generated_plannings(p_odd_name text, p_odd_sessions jsonb, p_even_name text, p_even_sessions jsonb) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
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
REVOKE ALL ON FUNCTION public.replace_generated_plannings(p_odd_name text, p_odd_sessions jsonb, p_even_name text, p_even_sessions jsonb) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.replace_generated_plannings(p_odd_name text, p_odd_sessions jsonb, p_even_name text, p_even_sessions jsonb) TO authenticated;

CREATE FUNCTION public.touch_timetable_session() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
begin
  new.updated_at := statement_timestamp();
  return new;
end;
$$;

CREATE TRIGGER timetable_session_updated BEFORE UPDATE ON public.timetable_sessions FOR EACH ROW EXECUTE FUNCTION public.touch_timetable_session();
