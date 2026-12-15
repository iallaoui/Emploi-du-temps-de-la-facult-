-- Keep the demo teaching load representative: every professor gets modules
-- from both odd and even semesters instead of only one academic period.
with ranked as (
  select
    program_code,
    semester_number,
    module_code,
    'demo-prof-' || (((row_number() over (
      partition by program_code
      order by semester_number, module_code
    ) - 1) % 13) + 1) as professor_code
  from public.semester_modules
)
update public.module_teaching_assignments a
set professor_code = ranked.professor_code
from ranked
where a.program_code = ranked.program_code
  and a.semester_number = ranked.semester_number
  and a.module_code = ranked.module_code;
