create or replace function public.get_change_availability(
  p_session uuid,
  p_weekday smallint,
  p_kind text
)
returns table(room_code text, starts_at time, ends_at time)
language plpgsql
security definer
set search_path = public
as $$
declare source_session public.timetable_sessions;
begin
  select s.* into source_session
  from public.timetable_sessions s
  where s.id = p_session
    and public.can_modify_timetable_session(s.id);
  if not found then raise exception 'Séance non autorisée.'; end if;

  return query
  with hours(start_at, end_at) as (
    values ('08:00:00'::time, '10:00:00'::time),
           ('10:00:00'::time, '12:00:00'::time),
           ('14:00:00'::time, '16:00:00'::time),
           ('16:00:00'::time, '18:00:00'::time)
  ), compatible_rooms as (
    select r.code from public.rooms r
    where (p_kind = 'lecture' and r.kind = 'amphitheater')
       or (p_kind = 'tutorial' and r.kind = 'tutorialRoom')
       or (p_kind = 'practical' and r.kind = 'lab')
  )
  select cr.code, h.start_at, h.end_at
  from compatible_rooms cr cross join hours h
  where not exists (
    select 1 from public.timetable_sessions other
    where other.timetable_id = source_session.timetable_id
      and other.id <> source_session.id
      and other.status = 'scheduled'
      and other.weekday = p_weekday
      and other.room_code = cr.code
      and other.starts_at < h.end_at and other.ends_at > h.start_at
  )
  and not exists (
    select 1 from public.timetable_sessions other
    where other.timetable_id = source_session.timetable_id
      and other.id <> source_session.id
      and other.status = 'scheduled'
      and other.weekday = p_weekday
      and other.professor_code = source_session.professor_code
      and other.starts_at < h.end_at and other.ends_at > h.start_at
  )
  and (source_session.group_code is null or not exists (
    select 1 from public.timetable_sessions other
    where other.timetable_id = source_session.timetable_id
      and other.id <> source_session.id
      and other.status = 'scheduled'
      and other.weekday = p_weekday
      and other.group_code = source_session.group_code
      and other.starts_at < h.end_at and other.ends_at > h.start_at
  ))
  order by h.start_at, cr.code;
end;
$$;

revoke execute on function public.get_change_availability(uuid, smallint, text) from public, anon;
grant execute on function public.get_change_availability(uuid, smallint, text) to authenticated;
