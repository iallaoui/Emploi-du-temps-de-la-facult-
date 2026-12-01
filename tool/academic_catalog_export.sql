select jsonb_build_object(
  'programs', (select jsonb_agg(to_jsonb(p) order by p.code) from public.programs p),
  'professors', (select jsonb_agg(to_jsonb(p) order by length(p.code), p.code)
                 from public.demo_professors p),
  'modules', (select jsonb_agg(to_jsonb(m) order by m.semester_number, m.program_code, m.module_code)
              from public.semester_modules m),
  'rooms', (select jsonb_agg(to_jsonb(r) order by r.code) from public.rooms r)
) as catalog;
