alter table public.demo_students
  add column if not exists study_year smallint
  generated always as ((semester_number + 1) / 2) stored;

grant select (study_year) on public.demo_students to authenticated;
