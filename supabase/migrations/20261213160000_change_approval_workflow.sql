alter table public.timetable_session_changes
  add column if not exists status text not null default 'pending'
    check (status in ('pending', 'approved', 'rejected')),
  add column if not exists reviewed_by uuid references auth.users(id),
  add column if not exists reviewed_at timestamptz;

-- Temporary changes are immediately usable; permanent changes require admin approval.
update public.timetable_session_changes
set status = 'approved'
where scope = 'weekly' and status = 'pending';

grant update (status, reviewed_by, reviewed_at) on public.timetable_session_changes to authenticated;

drop trigger if exists timetable_change_notification on public.timetable_session_changes;

create or replace function public.create_timetable_change_notification()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  insert into public.timetable_notifications(timetable_session_id, change_id, scope, title, message)
  values (
    new.timetable_session_id,
    new.id,
    new.scope,
    case
      when new.scope = 'weekly' then 'Changement cette semaine'
      else 'Demande de changement à valider'
    end,
    coalesce(nullif(new.reason, ''),
      case when new.scope = 'weekly'
        then 'Une séance a été modifiée cette semaine.'
        else 'Une demande de changement permanent attend validation.'
      end)
  );
  return new;
end;
$$;

create trigger timetable_change_notification
after insert on public.timetable_session_changes
for each row execute function public.create_timetable_change_notification();

create or replace function public.review_timetable_change(
  p_change_id uuid,
  p_approve boolean
)
returns void language plpgsql security definer set search_path = '' as $$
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
      reviewed_by = auth.uid(), reviewed_at = statement_timestamp()
  where id = p_change_id;

  if p_approve then
    update public.timetable_sessions
    set room_code = coalesce(requested.room_code, room_code),
        starts_at = coalesce(requested.starts_at, starts_at),
        ends_at = coalesce(requested.ends_at, ends_at)
    where id = requested.timetable_session_id;
  end if;
end;
$$;

revoke execute on function public.review_timetable_change(uuid, boolean) from public, anon;
grant execute on function public.review_timetable_change(uuid, boolean) to authenticated;
