-- Reset des données générées par l'architecture présente sur main.
-- Conserve le schéma et les migrations. Exécuter manuellement avant seed.sql.
begin;
truncate table
  public.demo_students,
  public.timetable_notifications,
  public.timetable_session_changes,
  public.timetable_sessions,
  public.timetables,
  public.semester_modules,
  public.program_semesters,
  public.rooms,
  public.programs,
  public.demo_professors
restart identity cascade;
commit;
