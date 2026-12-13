-- Mock read-only student directory owned by the simulated Main Service.
-- The timetable sub-service only consumes this academic context.

create table public.demo_students (
  id uuid primary key default gen_random_uuid(),
  apogee text not null unique,
  email text not null unique,
  demo_password text not null,
  program_code text not null references public.programs(code),
  semester_number smallint not null check (semester_number between 1 and 6),
  group_code text not null,
  academic_year text not null default '2026-2027',
  active boolean not null default true
);

create index demo_students_context_idx
  on public.demo_students(program_code, semester_number, group_code);

alter table public.demo_students enable row level security;
revoke all on public.demo_students from anon, authenticated;
grant select on public.demo_students to authenticated;

create policy "Authenticated users read demo student context"
  on public.demo_students for select to authenticated using (active);
