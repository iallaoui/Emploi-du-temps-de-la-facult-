-- Notifications must follow the student's group, independently from the
-- current timetable-session read policy (which may hide cancelled/changed rows).
create or replace function public.can_read_timetable_notification(p_notification uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.timetable_notifications n
    join public.timetable_sessions s on s.id = n.timetable_session_id
    join public.demo_students st on st.group_code = s.group_code
    where n.id = p_notification
      and st.email = (auth.jwt() ->> 'email')
      and st.active
      and public.has_app_role('student')
      and n.audience in ('students', 'all')
  )
  or exists (
    select 1 from public.timetable_notifications n
    where n.id = p_notification
      and n.audience = 'all'
      and public.has_app_role('generator')
  );
$$;

drop policy if exists "Users read targeted timetable notifications"
  on public.timetable_notifications;
drop policy if exists "Users read permitted timetable notifications"
  on public.timetable_notifications;
create policy "Users read targeted timetable notifications"
  on public.timetable_notifications for select to authenticated
  using (
    public.can_read_timetable_notification(id)
    or (audience = 'admin' and public.has_app_role('generator'))
  );

grant execute on function public.can_read_timetable_notification(uuid) to authenticated;

-- Keep review authorization compatible with both the Main Service role claim
-- and the demo admin account used by this sub-service.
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
  is_generator boolean;
begin
  is_generator := public.has_app_role('generator')
    or (auth.jwt() ->> 'email') = 'admin@faculte.demo';
  if not is_generator then
    raise exception 'Seul le gestionnaire peut valider une demande.';
  end if;

  select * into requested
  from public.timetable_session_changes
  where id = p_change_id
  for update;
  if not found then raise exception 'Demande introuvable.'; end if;
  if requested.status <> 'pending' then
    raise exception 'Demande déjà traitée: %.', requested.status;
  end if;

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

    -- change_id is unique: the pending admin notification is promoted to
    -- the student notification after approval instead of inserting a second
    -- row for the same change.
    update public.timetable_notifications
    set audience = 'students',
        title = case when requested.cancelled then 'Séance annulée'
                     else 'Emploi du temps modifié' end,
        message = case when requested.cancelled then 'La séance a été annulée.'
                       else 'Le changement a été confirmé par l’administration.' end
    where change_id = requested.id;
  end if;
end;
$$;

revoke execute on function public.review_timetable_change(uuid, boolean) from public, anon;
grant execute on function public.review_timetable_change(uuid, boolean) to authenticated;

-- Ensure the table is in realtime even if an earlier migration was skipped.
do $$
begin
  if not exists (
    select 1
    from pg_publication p
    join pg_publication_rel pr on pr.prpubid = p.oid
    join pg_class c on c.oid = pr.prrelid
    join pg_namespace n on n.oid = c.relnamespace
    where p.pubname = 'supabase_realtime'
      and n.nspname = 'public'
      and c.relname = 'timetable_notifications'
  ) then
    alter publication supabase_realtime add table public.timetable_notifications;
  end if;
end;
$$;
