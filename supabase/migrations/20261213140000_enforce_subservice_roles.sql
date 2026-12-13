-- Backend authorization for the timetable sub-service.
-- Main Service must put role in auth.app_metadata: generator, professor, student.

alter table public.demo_professors add column if not exists email text;
update public.demo_professors
set email = 'enseignant' || lpad(split_part(code, '-', 3), 2, '0') || '@faculte.demo'
where email is null;
alter table public.demo_professors alter column email set not null;
create unique index if not exists demo_professors_email_idx on public.demo_professors(email);

create or replace function public.has_app_role(p_role text)
returns boolean language sql stable set search_path = '' as $$
  select coalesce((auth.jwt() -> 'app_metadata' ->> 'role') = p_role, false);
$$;

create or replace function public.can_read_timetable_session(p_session uuid)
returns boolean language sql stable security definer set search_path = '' as $$
  select public.has_app_role('generator')
    or exists (
      select 1 from public.timetable_sessions s
      join public.demo_professors p on p.code = s.professor_code
      where s.id = p_session and public.has_app_role('professor')
        and p.email = (auth.jwt() ->> 'email')
    )
    or exists (
      select 1 from public.timetable_sessions s
      join public.demo_students st on st.group_code = s.group_code
      where s.id = p_session and public.has_app_role('student')
        and st.email = (auth.jwt() ->> 'email') and st.active
    );
$$;

drop policy if exists "Authenticated users read timetable sessions" on public.timetable_sessions;
create policy "Users read only permitted timetable sessions"
  on public.timetable_sessions for select to authenticated
  using (public.can_read_timetable_session(id));

drop policy if exists "Authenticated users read timetables" on public.timetables;
create policy "Users read only permitted timetables"
  on public.timetables for select to authenticated
  using (public.has_app_role('generator') or exists (
    select 1 from public.timetable_sessions s
    where s.timetable_id = timetables.id and public.can_read_timetable_session(s.id)
  ));

drop policy if exists "Users create their own timetables" on public.timetables;
create policy "Only generators create timetables"
  on public.timetables for insert to authenticated
  with check (public.has_app_role('generator') and created_by = (select auth.uid()));

drop policy if exists "Owners insert timetable sessions" on public.timetable_sessions;
create policy "Only generators insert timetable sessions"
  on public.timetable_sessions for insert to authenticated
  with check (public.has_app_role('generator') and exists (
    select 1 from public.timetables t
    where t.id = timetable_sessions.timetable_id and t.created_by = (select auth.uid())
  ));

drop policy if exists "Owners update timetable sessions" on public.timetable_sessions;
create policy "Only generators update timetable sessions"
  on public.timetable_sessions for update to authenticated
  using (public.has_app_role('generator')) with check (public.has_app_role('generator'));

drop policy if exists "Users read timetable changes" on public.timetable_session_changes;
create policy "Users read permitted timetable changes"
  on public.timetable_session_changes for select to authenticated
  using (public.can_read_timetable_session(timetable_session_id));

drop policy if exists "Users read timetable notifications" on public.timetable_notifications;
create policy "Users read permitted timetable notifications"
  on public.timetable_notifications for select to authenticated
  using (public.can_read_timetable_session(timetable_session_id));

drop policy if exists "Owners create timetable changes" on public.timetable_session_changes;
create policy "Generators create timetable changes"
  on public.timetable_session_changes for insert to authenticated
  with check (public.has_app_role('generator')
    and public.subservice_session_owner(timetable_session_id)
    and created_by = (select auth.uid()));

grant execute on function public.has_app_role(text) to authenticated;
grant execute on function public.can_read_timetable_session(uuid) to authenticated;
