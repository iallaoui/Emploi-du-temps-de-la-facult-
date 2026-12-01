create table public.programs (
  code text primary key,
  name text not null
);

create table public.program_semesters (
  program_code text not null references public.programs (code),
  semester_number smallint not null check (semester_number between 1 and 6),
  study_year smallint generated always as ((semester_number + 1) / 2) stored,
  period text generated always as (
    case when semester_number % 2 = 1 then 'autumn' else 'spring' end
  ) stored,
  primary key (program_code, semester_number)
);

create table public.semester_modules (
  program_code text not null,
  semester_number smallint not null,
  module_code text not null,
  title text not null,
  lectures_per_week smallint not null check (lectures_per_week >= 0),
  tutorials_per_week smallint not null check (tutorials_per_week >= 0),
  practicals_per_week smallint not null check (practicals_per_week >= 0),
  primary key (program_code, semester_number, module_code),
  foreign key (program_code, semester_number)
    references public.program_semesters (program_code, semester_number)
);

create table public.rooms (
  code text primary key,
  kind text not null check (kind in ('amphitheater', 'classroom', 'lab', 'tutorialRoom'))
);

alter table public.programs enable row level security;
alter table public.program_semesters enable row level security;
alter table public.semester_modules enable row level security;
alter table public.rooms enable row level security;

revoke all privileges on public.programs, public.program_semesters,
  public.semester_modules, public.rooms from anon, authenticated;
grant select on public.programs, public.program_semesters,
  public.semester_modules, public.rooms to authenticated;

create policy "Authenticated users read programs" on public.programs
  for select to authenticated using (true);
create policy "Authenticated users read semesters" on public.program_semesters
  for select to authenticated using (true);
create policy "Authenticated users read modules" on public.semester_modules
  for select to authenticated using (true);
create policy "Authenticated users read rooms" on public.rooms
  for select to authenticated using (true);
