-- Backend source of truth for professor changes and generator reviews.

create or replace function public.validate_timetable_change()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  source_session public.timetable_sessions;
  effective_room text;
  effective_start time;
  effective_end time;
  effective_weekday smallint;
begin
  select * into source_session
  from public.timetable_sessions
  where id = new.timetable_session_id;

  if not found then
    raise exception 'Séance introuvable.';
  end if;

  effective_room := coalesce(new.room_code, source_session.room_code);
  effective_start := coalesce(new.starts_at, source_session.starts_at);
  effective_end := coalesce(new.ends_at, source_session.ends_at);
  effective_weekday := coalesce(
    new.weekday,
    case
      when new.affected_date is not null
        then extract(isodow from new.affected_date)::smallint
      else source_session.weekday
    end
  );

  -- The source session is deliberately excluded: changing a session to its
  -- own current slot must not be reported as a professor/room conflict.
  if exists (
    select 1 from public.timetable_sessions other
    where other.timetable_id = source_session.timetable_id
      and other.id <> source_session.id
      and other.status = 'scheduled'
      and other.weekday = effective_weekday
      and other.room_code = effective_room
      and other.starts_at < effective_end
      and other.ends_at > effective_start
  ) then
    raise exception 'La salle est déjà occupée à cette heure.';
  end if;

  if source_session.professor_code is not null and exists (
    select 1 from public.timetable_sessions other
    where other.timetable_id = source_session.timetable_id
      and other.id <> source_session.id
      and other.status = 'scheduled'
      and other.weekday = effective_weekday
      and other.professor_code = source_session.professor_code
      and other.starts_at < effective_end
      and other.ends_at > effective_start
  ) then
    raise exception 'Le professeur est déjà occupé à cette heure.';
  end if;

  if source_session.group_code is not null and exists (
    select 1 from public.timetable_sessions other
    where other.timetable_id = source_session.timetable_id
      and other.id <> source_session.id
      and other.status = 'scheduled'
      and other.weekday = effective_weekday
      and other.group_code = source_session.group_code
      and other.starts_at < effective_end
      and other.ends_at > effective_start
  ) then
    raise exception 'Le groupe est déjà occupé à cette heure.';
  end if;

  return new;
end;
$$;

create or replace function public.review_timetable_change(
  p_change_id uuid,
  p_approve boolean
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  requested public.timetable_session_changes;
begin
  if not public.has_app_role('generator') then
    raise exception 'Seul le gestionnaire peut valider une demande.';
  end if;

  select * into requested
  from public.timetable_session_changes
  where id = p_change_id
  for update;

  if not found then raise exception 'Demande introuvable.'; end if;
  if requested.status <> 'pending' then raise exception 'Demande déjà traitée.'; end if;

  update public.timetable_session_changes
  set status = case when p_approve then 'approved' else 'rejected' end,
      reviewed_by = auth.uid(),
      reviewed_at = statement_timestamp()
  where id = p_change_id;

  if p_approve then
    update public.timetable_sessions
    set weekday = coalesce(requested.weekday, weekday),
        room_code = coalesce(requested.room_code, room_code),
        starts_at = coalesce(requested.starts_at, starts_at),
        ends_at = coalesce(requested.ends_at, ends_at),
        status = case when requested.cancelled then 'cancelled' else status end
    where id = requested.timetable_session_id;

    insert into public.timetable_notifications(
      timetable_session_id, change_id, scope, audience, title, message
    ) values (
      requested.timetable_session_id,
      requested.id,
      requested.scope,
      'students',
      case when requested.cancelled then 'Séance annulée'
           else 'Emploi du temps modifié' end,
      case when requested.cancelled then 'La séance a été annulée.'
           else 'Le changement a été confirmé par l’administration.' end
    );
  end if;
end;
$$;

revoke execute on function public.review_timetable_change(uuid, boolean) from public, anon;
grant execute on function public.review_timetable_change(uuid, boolean) to authenticated;

-- A definitive request must never mutate the published timetable on insert.
-- It becomes visible only from review_timetable_change(..., true).
create or replace function public.create_timetable_change_notification()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare source_session public.timetable_sessions;
begin
  select * into source_session from public.timetable_sessions where id = new.timetable_session_id;
  insert into public.timetable_notifications(
    timetable_session_id, change_id, scope, audience, title, message
  ) values (
    new.timetable_session_id,
    new.id,
    new.scope,
    case when new.scope = 'permanent' then 'admin' else 'students' end,
    case when new.cancelled then 'Séance annulée'
         when new.scope = 'weekly' then 'Changement cette semaine'
         else 'Demande de changement à valider' end,
    coalesce(nullif(new.reason, ''), 'Une modification de séance est disponible.')
  );
  return new;
end;
$$;

drop trigger if exists timetable_change_notification on public.timetable_session_changes;
create trigger timetable_change_notification
after insert on public.timetable_session_changes
for each row execute function public.create_timetable_change_notification();
