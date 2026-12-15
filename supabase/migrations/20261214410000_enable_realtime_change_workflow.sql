-- Realtime delivery for both sides of the workflow.
do $$
begin
  if not exists (
    select 1 from pg_publication p
    join pg_publication_rel pr on pr.prpubid = p.oid
    join pg_class c on c.oid = pr.prrelid
    join pg_namespace n on n.oid = c.relnamespace
    where p.pubname = 'supabase_realtime'
      and n.nspname = 'public' and c.relname = 'timetable_session_changes'
  ) then
    alter publication supabase_realtime add table public.timetable_session_changes;
  end if;
end;
$$;

do $$
begin
  if not exists (
    select 1 from pg_publication p
    join pg_publication_rel pr on pr.prpubid = p.oid
    join pg_class c on c.oid = pr.prrelid
    join pg_namespace n on n.oid = c.relnamespace
    where p.pubname = 'supabase_realtime'
      and n.nspname = 'public' and c.relname = 'timetable_notifications'
  ) then
    alter publication supabase_realtime add table public.timetable_notifications;
  end if;
end;
$$;
