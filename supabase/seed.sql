-- Jeu de simulation inspiré des maquettes SMI/SMA. Les fréquences sont fictives.
-- SMI et SMA : https://www.fst.ac.ma/site/sites/default/files/Filiere_SMI_2014.pdf
--              https://www.fst.ac.ma/site/sites/default/files/Filiere_SMA_2014.pdf
-- Options S6 : https://www.fsr.ac.ma/formation-licence-accordeon
begin;

insert into public.demo_professors (code, name, email)
select 'demo-prof-' || number, 'Prof. ' || number,
  'enseignant' || lpad(number::text, 2, '0') || '@faculte.demo'
from generate_series(1, 13) as professors(number)
on conflict do nothing;

insert into public.programs (code, name) values
  ('INFO', 'Informatique'),
  ('SMA', 'Mathématiques et applications')
on conflict do nothing;

insert into public.program_semesters (program_code, semester_number)
select program_code, number
from (values ('INFO'), ('SMA')) as programs(program_code)
cross join generate_series(1, 6) as semesters(number)
on conflict do nothing;

-- Student directory supplied by the simulated Main Service.
-- Two groups per program and semester provide fixtures for every study year.
insert into public.demo_students (
  id, apogee, email, demo_password, program_code, semester_number, group_code
)
select
  md5('demo-student-' || row_number() over (order by p.code, s.semester_number, g.number))::uuid,
  (26000000 + row_number() over (order by p.code, s.semester_number, g.number))::text,
  (26000000 + row_number() over (order by p.code, s.semester_number, g.number))::text || '@etudiant.faculte.demo',
  'FA' || lpad((100000 + row_number() over (order by p.code, s.semester_number, g.number))::text, 6, '0'),
  p.code,
  s.semester_number,
  p.code || '-G' || g.number
from public.programs p
cross join public.program_semesters s
cross join generate_series(1, 2) as g(number)
where s.program_code = p.code
on conflict (id) do nothing;

insert into public.semester_modules (
  program_code, semester_number, module_code, title,
  lectures_per_week, tutorials_per_week, practicals_per_week
) values
  ('INFO', 1, 'ANA1', 'Analyse 1 : suites et fonctions', 1, 1, 0),
  ('INFO', 1, 'ALG1', 'Algèbre 1 : arithmétique', 1, 1, 0),
  ('INFO', 1, 'ALG2', 'Algèbre 2 : polynômes', 1, 1, 0),
  ('INFO', 1, 'MEC', 'Mécanique du point', 1, 1, 0),
  ('INFO', 1, 'THM', 'Thermodynamique', 1, 0, 0),
  ('INFO', 1, 'INF1', 'Introduction à l’informatique', 1, 0, 1),
  ('INFO', 2, 'ANA2', 'Intégration', 1, 1, 0),
  ('INFO', 2, 'ANA3', 'Développements limités', 1, 1, 0),
  ('INFO', 2, 'ALG3', 'Matrices et espaces vectoriels', 1, 1, 0),
  ('INFO', 2, 'ELC', 'Électrostatique et électrocinétique', 1, 1, 0),
  ('INFO', 2, 'OPT', 'Optique géométrique', 1, 0, 0),
  ('INFO', 2, 'INF2', 'Algorithmique et programmation', 1, 0, 1),
  ('INFO', 3, 'PRG1', 'Programmation en C', 1, 0, 1),
  ('INFO', 3, 'ALG4', 'Algorithmique avancée', 1, 1, 0),
  ('INFO', 3, 'SYS1', 'Systèmes d’exploitation 1', 1, 0, 1),
  ('INFO', 3, 'STA', 'Probabilités et statistiques', 1, 1, 0),
  ('INFO', 3, 'WEB1', 'Technologies du Web', 1, 0, 1),
  ('INFO', 3, 'ELN', 'Électronique', 1, 0, 0),
  ('INFO', 4, 'PRG2', 'Programmation avancée', 1, 0, 1),
  ('INFO', 4, 'SDD', 'Structures de données', 1, 1, 0),
  ('INFO', 4, 'SYS2', 'Systèmes d’exploitation 2', 1, 0, 1),
  ('INFO', 4, 'NUM1', 'Analyse numérique 1', 1, 1, 0),
  ('INFO', 4, 'ARCH', 'Architecture des ordinateurs', 1, 0, 0),
  ('INFO', 4, 'EMG', 'Électromagnétisme', 1, 1, 0),
  ('INFO', 5, 'BDD', 'Bases de données', 1, 1, 0),
  ('INFO', 5, 'COMP', 'Compilation', 1, 0, 1),
  ('INFO', 5, 'RES', 'Réseaux informatiques', 1, 0, 1),
  ('INFO', 5, 'RO', 'Recherche opérationnelle', 1, 1, 0),
  ('INFO', 5, 'UML', 'Modélisation orientée objet', 1, 1, 0),
  ('INFO', 5, 'POO', 'Programmation orientée objet', 1, 0, 1),
  ('INFO', 6, 'MOB', 'Développement mobile', 1, 0, 2),
  ('INFO', 6, 'WEB2', 'Développement Web avancé', 1, 0, 1),
  ('INFO', 6, 'BDA', 'Bases de données avancées', 1, 0, 1),
  ('INFO', 6, 'GL', 'Génie logiciel', 1, 1, 0),
  ('INFO', 6, 'IHM', 'Interfaces homme-machine', 1, 0, 1),
  ('INFO', 6, 'PFE', 'Projet tutoré', 0, 0, 0),
  ('SMA', 1, 'ANA1', 'Analyse 1 : suites et fonctions', 1, 1, 0),
  ('SMA', 1, 'ALG1', 'Algèbre 1 : arithmétique', 1, 1, 0),
  ('SMA', 1, 'ALG2', 'Algèbre 2 : polynômes', 1, 1, 0),
  ('SMA', 1, 'MEC', 'Mécanique du point', 1, 1, 0),
  ('SMA', 1, 'THM', 'Thermodynamique', 1, 0, 0),
  ('SMA', 1, 'INF1', 'Introduction à l’informatique', 1, 0, 1),
  ('SMA', 2, 'ANA2', 'Intégration', 1, 1, 0),
  ('SMA', 2, 'ANA3', 'Développements limités', 1, 1, 0),
  ('SMA', 2, 'ALG3', 'Matrices et espaces vectoriels', 1, 1, 0),
  ('SMA', 2, 'ELC', 'Électrostatique et électrocinétique', 1, 1, 0),
  ('SMA', 2, 'OPT', 'Optique géométrique', 1, 0, 0),
  ('SMA', 2, 'INF2', 'Algorithmique et programmation', 1, 0, 1),
  ('SMA', 3, 'ANA4', 'Séries numériques et séries de fonctions', 1, 1, 0),
  ('SMA', 3, 'ANA5', 'Fonctions de plusieurs variables', 1, 1, 0),
  ('SMA', 3, 'ALG4M', 'Réduction des endomorphismes', 1, 1, 0),
  ('SMA', 3, 'STA', 'Probabilités et statistiques', 1, 1, 0),
  ('SMA', 3, 'EL2', 'Électricité', 1, 0, 0),
  ('SMA', 3, 'PRG1', 'Programmation en C', 1, 0, 1),
  ('SMA', 4, 'ANA6', 'Calcul intégral et formes différentielles', 1, 1, 0),
  ('SMA', 4, 'ALG5', 'Dualité et espaces euclidiens', 1, 1, 0),
  ('SMA', 4, 'ALG6', 'Structures algébriques', 1, 1, 0),
  ('SMA', 4, 'NUM1', 'Analyse numérique 1', 1, 1, 0),
  ('SMA', 4, 'SOL', 'Mécanique du solide', 1, 0, 0),
  ('SMA', 4, 'SDD', 'Structures de données', 1, 0, 1),
  ('SMA', 5, 'TOP', 'Topologie', 1, 1, 0),
  ('SMA', 5, 'INT', 'Théorie de l’intégration', 1, 1, 0),
  ('SMA', 5, 'DIFF', 'Calcul différentiel', 1, 1, 0),
  ('SMA', 5, 'RO', 'Recherche opérationnelle', 1, 0, 1),
  ('SMA', 5, 'NUM2', 'Analyse numérique 2', 1, 0, 1),
  ('SMA', 5, 'POO', 'Programmation orientée objet', 1, 0, 1),
  ('SMA', 6, 'GALOIS', 'Groupes finis et théorie de Galois', 1, 1, 0),
  ('SMA', 6, 'AF', 'Analyse fonctionnelle', 1, 1, 0),
  ('SMA', 6, 'EDP', 'Équations aux dérivées partielles', 1, 1, 0),
  ('SMA', 6, 'OPTIM', 'Optimisation', 1, 1, 0),
  ('SMA', 6, 'MOD', 'Modélisation et simulation', 1, 0, 1),
  ('SMA', 6, 'PFE', 'Projet tutoré', 0, 0, 0)
on conflict do nothing;

insert into public.module_teaching_assignments (
  program_code, semester_number, module_code, professor_code
)
select program_code, semester_number, module_code,
  'demo-prof-' || (((row_number() over (order by program_code, semester_number, module_code) - 1) % 13) + 1)
from public.semester_modules
on conflict do nothing;

insert into public.rooms (code, kind)
select prefix || '-' || number, kind
from (values
  ('AMPHI', 'amphitheater', 3),
  ('SALLE', 'classroom', 4),
  ('TP', 'lab', 4),
  ('TD', 'tutorialRoom', 4)
) as room_types(prefix, kind, room_count)
cross join lateral generate_series(1, room_count) as rooms(number)
on conflict do nothing;

commit;
