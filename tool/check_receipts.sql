-- Executed only in the ephemeral fixture cluster.
insert into auth.users values ('10000000-0000-0000-0000-000000000001');
create or replace function auth.uid() returns uuid language sql as $$ select '10000000-0000-0000-0000-000000000001'::uuid $$;
create or replace function auth.jwt() returns jsonb language sql as $$ select '{"email":"26000001@etudiant.faculte.demo","app_metadata":{"role":"student"}}'::jsonb $$;
grant usage on schema auth to authenticated;
insert into public.timetables(name) values ('Test');
insert into public.timetable_sessions(timetable_id,program_codes,semester_number,module_code,professor_code,room_code,kind,weekday,starts_at,ends_at)
select id,array['INFO'],1,'ALG1','demo-prof-1','AMPHI-1','lecture',1,'08:00','10:00' from public.timetables;
insert into public.timetable_notifications(timetable_session_id,scope,audience,title,message)
select id,'weekly','students','Test','Test' from public.timetable_sessions;
set role authenticated;
do $$
declare ids uuid[];
begin
  select array_agg(id) into ids from public.timetable_notifications;
  if cardinality(ids) is distinct from 1 then raise exception 'Annonce absente'; end if;
  perform public.mark_timetable_notifications_read(ids);
  perform public.mark_timetable_notifications_read(ids);
  if (select count(*) from public.timetable_notification_reads)<>1 then raise exception 'Lecture non enregistrée'; end if;
end $$;
reset role;
