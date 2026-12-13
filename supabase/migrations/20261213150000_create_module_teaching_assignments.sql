create table public.module_teaching_assignments (
  program_code text not null,
  semester_number smallint not null,
  module_code text not null,
  professor_code text not null references public.demo_professors(code),
  primary key (program_code, semester_number, module_code),
  foreign key (program_code, semester_number, module_code)
    references public.semester_modules(program_code, semester_number, module_code)
    on delete cascade
);

alter table public.module_teaching_assignments enable row level security;
revoke all on public.module_teaching_assignments from anon, authenticated;
grant select on public.module_teaching_assignments to authenticated;
create policy "Authenticated users read teaching assignments"
  on public.module_teaching_assignments for select to authenticated using (true);

-- The demo campus keeps three amphitheaters, enough for the two programs.
delete from public.rooms where kind = 'amphitheater' and code not in ('AMPHI-1', 'AMPHI-2', 'AMPHI-3');
