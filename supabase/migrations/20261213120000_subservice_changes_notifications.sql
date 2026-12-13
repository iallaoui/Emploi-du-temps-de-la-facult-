-- Emploi du temps sub-service.
-- L'identité reste fournie par le Main Service via auth.uid().

create table public.timetable_session_changes (
  id uuid primary key default gen_random_uuid(),
  timetable_session_id uuid not null references public.timetable_sessions(id) on delete cascade,
  scope text not null check (scope in ('permanent', 'weekly')),
  affected_date date,
  room_code text references public.rooms(code),
  starts_at time,
  ends_at time,
  reason text not null default '',
  created_by uuid not null default auth.uid() references auth.users(id),
  created_at timestamptz not null default statement_timestamp(),
  check ((scope = 'weekly' and affected_date is not null) or (scope = 'permanent' and affected_date is null)),
  check ((starts_at is null and ends_at is null) or (starts_at is not null and ends_at is not null and ends_at > starts_at))
);

create table public.timetable_notifications (
  id uuid primary key default gen_random_uuid(),
  timetable_session_id uuid not null references public.timetable_sessions(id) on delete cascade,
  change_id uuid unique references public.timetable_session_changes(id) on delete cascade,
  scope text not null check (scope in ('permanent', 'weekly')),
  title text not null check (char_length(title) between 1 and 140),
  message text not null check (char_length(message) between 1 and 2000),
  created_at timestamptz not null default statement_timestamp()
);

create index timetable_changes_session_idx on public.timetable_session_changes(timetable_session_id, affected_date);
create index timetable_notifications_created_idx on public.timetable_notifications(created_at desc);

alter table public.timetable_session_changes enable row level security;
alter table public.timetable_notifications enable row level security;
revoke all on public.timetable_session_changes, public.timetable_notifications from anon, authenticated;
grant select, insert on public.timetable_session_changes to authenticated;
grant select on public.timetable_notifications to authenticated;

create function public.subservice_session_owner(p_session uuid)
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.timetable_sessions s
    join public.timetables t on t.id = s.timetable_id
    where s.id = p_session and t.created_by = (select auth.uid())
  );
$$;

create policy "Owners create timetable changes"
  on public.timetable_session_changes for insert to authenticated
  with check (public.subservice_session_owner(timetable_session_id) and created_by = (select auth.uid()));

create policy "Users read timetable changes"
  on public.timetable_session_changes for select to authenticated using (true);

create policy "Users read timetable notifications"
  on public.timetable_notifications for select to authenticated using (true);

create function public.validate_timetable_change()
returns trigger language plpgsql security definer set search_path = '' as $$
declare
  source_session public.timetable_sessions;
  effective_room text;
  effective_start time;
  effective_end time;
  effective_weekday smallint;
begin
  select * into source_session from public.timetable_sessions where id = new.timetable_session_id;
  if not found then raise exception 'Séance introuvable.'; end if;

  effective_room := coalesce(new.room_code, source_session.room_code);
  effective_start := coalesce(new.starts_at, source_session.starts_at);
  effective_end := coalesce(new.ends_at, source_session.ends_at);
  effective_weekday := case when new.affected_date is null then source_session.weekday else extract(isodow from new.affected_date)::smallint end;

  if exists (
    select 1 from public.timetable_sessions other
    where other.timetable_id = source_session.timetable_id
      and other.id <> source_session.id
      and other.weekday = effective_weekday
      and other.status = 'scheduled'
      and other.room_code = effective_room
      and other.starts_at < effective_end and other.ends_at > effective_start
  ) then raise exception 'La salle est déjà occupée à cette heure.'; end if;

  if source_session.professor_code is not null and exists (
    select 1 from public.timetable_sessions other
    where other.timetable_id = source_session.timetable_id
      and other.id <> source_session.id
      and other.weekday = effective_weekday
      and other.status = 'scheduled'
      and other.professor_code = source_session.professor_code
      and other.starts_at < effective_end and other.ends_at > effective_start
  ) then raise exception 'Le professeur est déjà occupé à cette heure.'; end if;

  if source_session.group_code is not null and exists (
    select 1 from public.timetable_sessions other
    where other.timetable_id = source_session.timetable_id
      and other.id <> source_session.id
      and other.weekday = effective_weekday
      and other.status = 'scheduled'
      and other.group_code = source_session.group_code
      and other.starts_at < effective_end and other.ends_at > effective_start
  ) then raise exception 'Le groupe est déjà occupé à cette heure.'; end if;

  if new.scope = 'weekly' and new.affected_date is null then
    raise exception 'Une modification hebdomadaire doit avoir une date.';
  end if;
  return new;
end;
$$;

create trigger timetable_change_validation
before insert on public.timetable_session_changes
for each row execute function public.validate_timetable_change();

create function public.create_timetable_change_notification()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if new.scope = 'permanent' then
    update public.timetable_sessions
    set room_code = coalesce(new.room_code, room_code),
        starts_at = coalesce(new.starts_at, starts_at),
        ends_at = coalesce(new.ends_at, ends_at)
    where id = new.timetable_session_id;
  end if;
  insert into public.timetable_notifications(timetable_session_id, change_id, scope, title, message)
  values (
    new.timetable_session_id,
    new.id,
    new.scope,
    case when new.scope = 'weekly' then 'Changement cette semaine' else 'Emploi du temps modifié' end,
    coalesce(nullif(new.reason, ''), 'Une séance a été modifiée.')
  );
  return new;
end;
$$;

create trigger timetable_change_notification
after insert on public.timetable_session_changes
for each row execute function public.create_timetable_change_notification();

alter publication supabase_realtime add table public.timetable_notifications;

revoke all on function public.subservice_session_owner(uuid) from public;
revoke all on function public.validate_timetable_change() from public;
revoke all on function public.create_timetable_change_notification() from public;
