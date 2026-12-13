create or replace function public.replace_generated_plannings(
  p_odd_name text,
  p_odd_sessions jsonb,
  p_even_name text,
  p_even_sessions jsonb
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  delete from public.timetables where created_by = (select auth.uid());

  perform public.create_timetable(p_odd_name, p_odd_sessions);
  perform public.create_timetable(p_even_name, p_even_sessions);
end;
$$;

revoke execute on function public.replace_generated_plannings(text, jsonb, text, jsonb) from public, anon;
grant execute on function public.replace_generated_plannings(text, jsonb, text, jsonb) to authenticated;
