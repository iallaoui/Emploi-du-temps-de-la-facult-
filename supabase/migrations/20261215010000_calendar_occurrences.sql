-- affected_date is the destination. Older clients moved forward from the source.
alter table public.timetable_session_changes add column original_date date;
update public.timetable_session_changes c
set original_date = c.affected_date -
  ((extract(isodow from c.affected_date)::int - s.weekday + 7) % 7)
from public.timetable_sessions s
where s.id = c.timetable_session_id and c.scope = 'weekly';

alter table public.timetable_session_changes add constraint weekly_original_date
  check ((scope = 'weekly') = (original_date is not null));
create index weekly_occurrence_idx on public.timetable_session_changes
  (timetable_session_id, original_date, created_at desc, id desc)
  where scope = 'weekly' and status = 'approved';

create function public.available_change_slots(p_session uuid, p_weekday smallint, p_original date)
returns table(room_code text, starts_at time, ends_at time)
language plpgsql security definer set search_path = '' as $$
declare
  src public.timetable_sessions;
  target_day date;
begin
  select s.* into src from public.timetable_sessions s
  where s.id=p_session and s.status='scheduled' and public.can_modify_timetable_session(s.id);
  if not found then raise exception 'Séance non autorisée.'; end if;
  if p_weekday not between 1 and 5 then return; end if;
  target_day := p_original - src.weekday::int + p_weekday::int;
  if p_original is not null and (
    extract(isodow from p_original) <> src.weekday or
    exists (select from (values (p_original),(target_day)) d(dt)
      where not ((src.semester_number%2=1 and extract(month from dt) between 9 and 12)
          or (src.semester_number%2=0 and extract(month from dt) between 2 and 6)))
  ) then return; end if;

  return query
  with others as (
    select s.* from public.timetable_sessions s
    where s.timetable_id=src.timetable_id and s.status='scheduled' and s.id<>src.id
  ), latest as (
    select distinct on (c.timetable_session_id,c.original_date) c.*
    from public.timetable_session_changes c join others o on o.id=c.timetable_session_id
    where c.scope='weekly' and c.status='approved'
    order by c.timetable_session_id,c.original_date,c.created_at desc,c.id desc
  ), busy as (
    select o.id,o.room_code as room,o.starts_at as t1,o.ends_at as t2
    from others o where o.weekday=p_weekday and not exists (
      select from latest l where l.timetable_session_id=o.id and l.original_date=target_day
    )
    union all
    select o.id,coalesce(l.room_code,o.room_code),coalesce(l.starts_at,o.starts_at),
      coalesce(l.ends_at,o.ends_at)
    from latest l join others o on o.id=l.timetable_session_id
    where not l.cancelled and (l.affected_date=target_day or
      (p_original is null and l.affected_date>=current_date and extract(isodow from l.affected_date)=p_weekday))
  )
  select r.code::text,h.t,h.t+interval '2 hours'
  from public.rooms r cross join (values (time '08:00'),(time '10:00'),(time '14:00'),(time '16:00')) h(t)
  where r.kind::text=case src.kind when 'lecture' then 'amphitheater'
    when 'tutorial' then 'tutorialRoom' when 'practical' then 'lab' end
  and not (src.weekday=p_weekday and src.room_code=r.code and src.starts_at=h.t)
  and not exists (
    select from busy b join others o on o.id=b.id
    where b.t1<h.t+interval '2 hours' and b.t2>h.t and
      (b.room=r.code or o.professor_code=src.professor_code or
       (o.semester_number=src.semester_number and o.program_codes && src.program_codes
        and (o.kind='lecture' or src.kind='lecture' or o.group_code=src.group_code)))
  ) order by h.t,r.code;
end;
$$;
revoke all on function public.available_change_slots(uuid,smallint,date) from public;
grant execute on function public.available_change_slots(uuid,smallint,date) to authenticated;

create or replace function public.validate_timetable_change()
returns trigger language plpgsql security definer set search_path = '' as $$
declare
  src public.timetable_sessions;
begin
  select * into strict src from public.timetable_sessions where id=new.timetable_session_id;
  perform 1 from public.timetables where id=src.timetable_id for update;
  select * into strict src from public.timetable_sessions where id=new.timetable_session_id;
  new.weekday := coalesce(new.weekday,extract(isodow from new.affected_date)::smallint,src.weekday);
  if new.scope='weekly' then
    new.original_date := coalesce(new.original_date,new.affected_date -
      ((extract(isodow from new.affected_date)::int-src.weekday+7)%7));
    if extract(isodow from new.original_date)<>src.weekday or
       new.affected_date<>new.original_date-src.weekday::int+new.weekday::int then
      raise exception 'Les dates ne correspondent pas à la semaine choisie.';
    end if;
  end if;
  if not new.cancelled and not exists (
    select from public.available_change_slots(src.id,new.weekday::smallint,new.original_date) a
    where a.room_code=coalesce(new.room_code,src.room_code)
      and a.starts_at=coalesce(new.starts_at,src.starts_at)
      and a.ends_at=coalesce(new.ends_at,src.ends_at)
  ) then raise exception 'Ce créneau est indisponible. Choisissez une autre salle ou un autre horaire.';
  end if;
  return new;
end;
$$;

create trigger recheck_permanent_slot before update of status on public.timetable_session_changes
for each row when (old.status='pending' and new.status='approved' and new.scope='permanent')
execute function public.validate_timetable_change();
