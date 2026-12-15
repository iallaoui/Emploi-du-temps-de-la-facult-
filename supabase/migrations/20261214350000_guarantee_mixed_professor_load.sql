-- Ensure every demo professor has at least one even-semester assignment.
-- Existing odd-semester assignments are preserved.
with even_rows as (
  select
    ctid,
    row_number() over (order by program_code, semester_number, module_code) as rn
  from public.module_teaching_assignments
  where semester_number in (2, 4, 6)
)
update public.module_teaching_assignments a
set professor_code = 'demo-prof-' || (((even_rows.rn - 1) % 13) + 1)
from even_rows
where a.ctid = even_rows.ctid;
