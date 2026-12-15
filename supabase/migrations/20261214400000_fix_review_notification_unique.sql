-- One change has one notification row (change_id is unique). On approval,
-- promote the admin notification to the students instead of inserting twice.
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
  if not (public.has_app_role('generator')
      or (auth.jwt() ->> 'email') = 'admin@faculte.demo') then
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
