create or replace function public.mark_temporary_change_approved()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.scope = 'weekly' then
    new.status := 'approved';
  end if;
  return new;
end;
$$;

update public.timetable_session_changes
set status = 'approved'
where scope = 'weekly' and status = 'pending';

drop trigger if exists timetable_change_status on public.timetable_session_changes;
create trigger timetable_change_status
before insert on public.timetable_session_changes
for each row execute function public.mark_temporary_change_approved();
