create or replace function public.resolve_current_identity()
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare
  current_email text := lower(auth.jwt() ->> 'email');
  student_row record;
  professor_row record;
begin
  if current_email = 'admin@faculte.demo'
    or (auth.jwt() -> 'app_metadata' ->> 'role') = 'generator' then
    return jsonb_build_object(
      'role', 'generator', 'account_id', 'demo-admin',
      'name', 'Administration', 'group_code', null
    );
  end if;

  select code, name into professor_row
  from public.demo_professors where lower(email) = current_email;
  if found then
    return jsonb_build_object(
      'role', 'professor', 'account_id', professor_row.code,
      'name', professor_row.name, 'group_code', null
    );
  end if;

  select apogee, group_code, semester_number into student_row
  from public.demo_students where lower(email) = current_email and active;
  if found then
    return jsonb_build_object(
      'role', 'student', 'account_id', student_row.apogee,
      'name', 'Étudiant ' || student_row.apogee,
      'group_code', student_row.group_code,
      'semester_number', student_row.semester_number
    );
  end if;

  return null;
end;
$$;

revoke execute on function public.resolve_current_identity() from public, anon;
grant execute on function public.resolve_current_identity() to authenticated;
