-- Cluster de test local uniquement, après check_receipts.sql.
create or replace function auth.jwt() returns jsonb language sql as $$ select '{"email":"enseignant01@faculte.demo","app_metadata":{"role":"professor"}}'::jsonb $$;
set role authenticated;
insert into public.timetable_session_changes(timetable_session_id,scope,weekday,original_date,affected_date,room_code,starts_at,ends_at)
select id,'weekly',2,'2026-12-14','2026-12-15','AMPHI-2','10:00','12:00' from public.timetable_sessions;
insert into public.timetable_session_changes(timetable_session_id,scope,weekday,room_code,starts_at,ends_at)
select id,'permanent',3,'AMPHI-3','14:00','16:00' from public.timetable_sessions;
reset role;
do $$ begin
  assert exists(select from public.timetable_session_changes where scope='weekly' and status='approved');
  assert exists(select from public.timetable_notifications where scope='weekly' and audience='students' and change_id is not null);
  assert exists(select from public.timetable_notifications where audience='admin');
  assert exists(select from public.timetable_sessions where room_code='AMPHI-1');
end $$;
create or replace function auth.jwt() returns jsonb language sql as $$ select '{"email":"admin@faculte.demo","app_metadata":{"role":"generator"}}'::jsonb $$;
set role authenticated;
select public.review_timetable_change(id,true) from public.timetable_session_changes where scope='permanent';
reset role;
do $$ begin
  assert exists(select from public.timetable_sessions where weekday=3 and room_code='AMPHI-3' and starts_at='14:00');
  assert exists(select from public.timetable_notifications where audience='students' and scope='permanent');
  assert (select count(*) from pg_publication_tables where pubname='supabase_realtime')=4;
end $$;
