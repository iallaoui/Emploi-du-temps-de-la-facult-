alter table public.timetable_session_changes
  add column if not exists weekday smallint check (weekday between 1 and 6);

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
    set weekday = coalesce(requested.weekday, weekday),
        room_code = coalesce(requested.room_code, room_code),
        starts_at = coalesce(requested.starts_at, starts_at),
        ends_at = coalesce(requested.ends_at, ends_at)
    where id = requested.timetable_session_id;
  end if;
end;
$$;

grant update (weekday) on public.timetable_session_changes to authenticated;
grant update (weekday) on public.timetable_sessions to authenticated;
