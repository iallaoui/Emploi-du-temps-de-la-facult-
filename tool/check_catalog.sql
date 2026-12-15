  do $$ begin
    if exists (
      select 1 from demo_professors p
      left join module_teaching_assignments a on p.code=a.professor_code
      left join semester_modules m using (program_code,semester_number,module_code)
      group by p.code having count(distinct a.semester_number%2)
        filter (where m.lectures_per_week+m.tutorials_per_week+m.practicals_per_week>0) < 2
    ) then raise exception 'Affectations incomplètes'; end if;
    if (select count(*) from demo_students) <> 24 or
       (select count(distinct (program_code,study_year,group_code)) from demo_students) <> 12
    then raise exception 'Effectif incorrect'; end if;
    if (select count(*) from rooms where kind='amphitheater') <> 5 or
       (select count(*) from rooms where kind='tutorialRoom') <> 4 or
       (select count(*) from rooms where kind='lab') <> 4
    then raise exception 'Inventaire incorrect'; end if;
  end $$;
  select count(*) as students from public.demo_students;
  select kind,count(*) from public.rooms group by kind;
