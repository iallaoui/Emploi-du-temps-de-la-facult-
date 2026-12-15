alter table public.timetable_session_changes
  add column if not exists cancelled boolean not null default false;

create or replace function public.describe_timetable_change(
  p_change public.timetable_session_changes,
  p_source public.timetable_sessions
)
returns text language plpgsql immutable set search_path = public as $$
declare details text[] := array[]::text[];
begin
  if p_change.cancelled then
    return 'La séance a été annulée.';
  end if;
  if p_change.weekday is not null and p_change.weekday <> p_source.weekday then
    details := array_append(details, 'le jour');
  end if;
  if p_change.starts_at is not null and
     (p_change.starts_at <> p_source.starts_at or p_change.ends_at <> p_source.ends_at) then
    details := array_append(details, 'l’horaire');
  end if;
  if p_change.room_code is not null and p_change.room_code <> p_source.room_code then
    details := array_append(details, 'la salle');
  end if;
  if cardinality(details) = 0 then return 'Aucun changement détecté.'; end if;
  return 'Changement de ' || array_to_string(details, ', ') || '.';
end;
$$;

create or replace function public.create_timetable_change_notification()
returns trigger language plpgsql security definer set search_path = public as $$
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
    public.describe_timetable_change(new, source_session)
  );
  return new;
end;
$$;

grant execute on function public.review_timetable_change(uuid, boolean) to authenticated;

drop trigger if exists timetable_change_notification on public.timetable_session_changes;
create trigger timetable_change_notification
after insert on public.timetable_session_changes
for each row execute function public.create_timetable_change_notification();

create or replace function public.review_timetable_change(
  p_change_id uuid, p_approve boolean
)
returns void language plpgsql security definer set search_path = public as $$
declare requested public.timetable_session_changes;
begin
  if not public.has_app_role('generator') then
    raise exception 'Seul le gestionnaire peut valider une demande.';
  end if;
  select * into requested from public.timetable_session_changes
  where id = p_change_id for update;
  if not found then raise exception 'Demande introuvable.'; end if;
  if requested.status <> 'pending' then raise exception 'Demande déjà traitée.'; end if;

  update public.timetable_session_changes
  set status = case when p_approve then 'approved' else 'rejected' end,
      reviewed_by = auth.uid(), reviewed_at = statement_timestamp()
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
      requested.timetable_session_id, requested.id, requested.scope, 'students',
      case when requested.cancelled then 'Séance annulée' else 'Emploi du temps modifié' end,
      case when requested.cancelled then 'La séance a été annulée.'
           else 'Le changement a été confirmé par l’administration.' end
    );
  end if;
end;
$$;
