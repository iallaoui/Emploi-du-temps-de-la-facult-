alter table public.timetable_notifications
  add column if not exists audience text not null default 'students'
    check (audience in ('students', 'admin', 'all'));

drop policy if exists "Users read permitted timetable notifications" on public.timetable_notifications;
create policy "Users read targeted timetable notifications"
  on public.timetable_notifications for select to authenticated
  using (
    audience = 'all'
    or (audience = 'admin' and public.has_app_role('generator'))
    or (audience = 'students' and public.can_read_timetable_session(timetable_session_id))
  );

create or replace function public.create_timetable_change_notification()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  insert into public.timetable_notifications(
    timetable_session_id, change_id, scope, audience, title, message
  ) values (
    new.timetable_session_id,
    new.id,
    new.scope,
    case when new.scope = 'permanent' then 'admin' else 'students' end,
    case when new.scope = 'weekly' then 'Changement cette semaine'
         else 'Demande de changement à valider' end,
    coalesce(nullif(new.reason, ''),
      case when new.scope = 'weekly'
        then 'Une séance a été modifiée cette semaine.'
        else 'Une demande de changement permanent attend validation.' end)
  );
  return new;
end;
$$;

create or replace function public.review_timetable_change(
  p_change_id uuid, p_approve boolean
)
returns void language plpgsql security definer set search_path = '' as $$
declare requested public.timetable_session_changes;
begin
  if not public.has_app_role('generator') then raise exception 'Seul le gestionnaire peut valider une demande.'; end if;
  select * into requested from public.timetable_session_changes where id = p_change_id for update;
  if not found then raise exception 'Demande introuvable.'; end if;
  if requested.status <> 'pending' then raise exception 'Demande déjà traitée.'; end if;
  update public.timetable_session_changes set status = case when p_approve then 'approved' else 'rejected' end,
    reviewed_by = auth.uid(), reviewed_at = statement_timestamp() where id = p_change_id;
  if p_approve then
    update public.timetable_sessions set weekday = coalesce(requested.weekday, weekday),
      room_code = coalesce(requested.room_code, room_code), starts_at = coalesce(requested.starts_at, starts_at),
      ends_at = coalesce(requested.ends_at, ends_at) where id = requested.timetable_session_id;
    insert into public.timetable_notifications(timetable_session_id, change_id, scope, audience, title, message)
      values (requested.timetable_session_id, requested.id, requested.scope, 'students',
        'Emploi du temps modifié', 'Le changement a été confirmé par l’administration.');
  end if;
end;
$$;
