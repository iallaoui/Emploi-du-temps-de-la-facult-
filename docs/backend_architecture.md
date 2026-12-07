# Backend Supabase

Les migrations dans `supabase/migrations/` définissent le catalogue académique
(filières, semestres, modules, salles) et les profils des professeurs de
démonstration. `supabase/seed.sql` fournit les données de démarrage. Les
politiques RLS des migrations autorisent la lecture à partir d'une session
authentifiée.

Les plannings générés sont stockés dans `timetables` et leurs séances dans
`timetable_sessions`. L’appel `create_timetable(p_name, p_sessions)` enregistre
le planning et toutes ses séances en une seule transaction. Pour chaque séance,
envoyer `program_codes`, `module_code`, `room_code`, `kind`, `weekday`
(1 = lundi, 6 = samedi), `starts_at` et `ends_at`. `group_code` et
`professor_code` sont facultatifs.

Les utilisateurs authentifiés peuvent lire les plannings. Le créateur peut
déplacer une séance de la grille hebdomadaire, changer sa salle ou l’annuler.
La modification conserve son identifiant, renseigne `updated_at` et peut être
suivie avec Supabase Realtime.

Le frontend utilise encore son catalogue de démonstration et ses préférences
locales. L’authentification et le raccordement à Supabase restent à brancher.
