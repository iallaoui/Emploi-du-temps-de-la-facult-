create table public.timetables (
  id uuid primary key default gen_random_uuid(),
  name text not null check (btrim(name) <> ''),
  created_by uuid not null default auth.uid() references auth.users (id),
  created_at timestamptz not null default statement_timestamp()
);

create table public.timetable_sessions (
  id uuid primary key default gen_random_uuid(),
  timetable_id uuid not null references public.timetables (id) on delete cascade,
  program_codes text[] not null check (cardinality(program_codes) > 0),
  group_code text,
  module_code text not null check (btrim(module_code) <> ''),
  professor_code text references public.demo_professors (code),
  room_code text not null references public.rooms (code),
  kind text not null check (kind in ('lecture', 'tutorial', 'practical')),
  weekday smallint not null check (weekday between 1 and 6),
  starts_at time not null,
  ends_at time not null check (ends_at > starts_at),
  status text not null default 'scheduled' check (status in ('scheduled', 'cancelled')),
  created_at timestamptz not null default statement_timestamp(),
  updated_at timestamptz not null default statement_timestamp()
);

create index timetable_sessions_by_timetable
  on public.timetable_sessions (timetable_id, weekday, starts_at);

alter table public.timetables enable row level security;
alter table public.timetable_sessions enable row level security;

revoke all on public.timetables, public.timetable_sessions from anon, authenticated;
grant select on public.timetables, public.timetable_sessions to authenticated;
grant insert (name) on public.timetables to authenticated;
grant insert (
  timetable_id, program_codes, group_code, module_code, professor_code,
  room_code, kind, weekday, starts_at, ends_at
) on public.timetable_sessions to authenticated;
grant update (professor_code, room_code, weekday, starts_at, ends_at, status)
  on public.timetable_sessions to authenticated;

create policy "Authenticated users read timetables"
  on public.timetables for select to authenticated using (true);
create policy "Users create their own timetables"
  on public.timetables for insert to authenticated
  with check (created_by = (select auth.uid()));
create policy "Authenticated users read timetable sessions"
  on public.timetable_sessions for select to authenticated using (true);
create policy "Owners insert timetable sessions"
  on public.timetable_sessions for insert to authenticated
  with check (exists (
    select 1 from public.timetables as timetable
    where timetable.id = timetable_sessions.timetable_id
      and timetable.created_by = (select auth.uid())
  ));
create policy "Owners update timetable sessions"
  on public.timetable_sessions for update to authenticated
  using (exists (
    select 1 from public.timetables as timetable
    where timetable.id = timetable_sessions.timetable_id
      and timetable.created_by = (select auth.uid())
  ));

create function public.create_timetable(p_name text, p_sessions jsonb)
returns uuid
language plpgsql
security invoker
set search_path = ''
as $$
declare
  new_timetable_id uuid;
begin
  if jsonb_typeof(p_sessions) is distinct from 'array' then
    raise exception 'Les séances doivent être fournies dans un tableau.';
  end if;
  if jsonb_array_length(p_sessions) = 0 then
    raise exception 'Un emploi du temps doit contenir au moins une séance.';
  end if;

  insert into public.timetables (name) values (p_name)
  returning id into new_timetable_id;

  insert into public.timetable_sessions (
    timetable_id, program_codes, group_code, module_code, professor_code,
    room_code, kind, weekday, starts_at, ends_at
  )
  select new_timetable_id, program_codes, group_code, module_code, professor_code,
    room_code, kind, weekday, starts_at, ends_at
  from jsonb_populate_recordset(null::public.timetable_sessions, p_sessions);

  return new_timetable_id;
end;
$$;

revoke execute on function public.create_timetable(text, jsonb) from public, anon;
grant execute on function public.create_timetable(text, jsonb) to authenticated;

create function public.touch_timetable_session()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := statement_timestamp();
  return new;
end;
$$;

create trigger timetable_session_updated
before update on public.timetable_sessions
for each row execute function public.touch_timetable_session();

alter publication supabase_realtime add table public.timetable_sessions;
