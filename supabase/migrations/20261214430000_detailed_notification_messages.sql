create or replace function public.create_timetable_change_notification()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare source_session public.timetable_sessions;
begin
  select * into source_session
  from public.timetable_sessions
  where id = new.timetable_session_id;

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

drop trigger if exists timetable_change_notification
  on public.timetable_session_changes;
create trigger timetable_change_notification
after insert on public.timetable_session_changes
for each row execute function public.create_timetable_change_notification();
