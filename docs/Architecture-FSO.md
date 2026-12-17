# Architecture du planning

## Le sous-service dans le système universitaire

Le service principal est responsable des comptes, des inscriptions et du catalogue. Dans la démonstration, Supabase Auth et les tables de scolarité simulent ce service. Après la connexion, le serveur détermine le rôle et le contexte de l’utilisateur. Le sous-service gère les séances, les demandes de modification et les annonces.

Les [diagrammes UML](Conception-UML-FSO.pdf) décrivent les acteurs et les composants (pages 1 et 2), les relations entre les données (pages 3 et 4), la connexion et la publication (pages 5 et 6), les changements (pages 7 à 9) et la lecture des annonces (page 10).

## Trois couches

- **Domain** contient les entités, les contraintes de salles et de groupes, la génération des deux périodes et le calcul des occurrences par date. Ces règles peuvent être testées sans Flutter ni connexion.
- **Data** interroge Supabase, convertit les lignes reçues, enregistre les instantanés locaux et synchronise les lectures.
- **Presentation** affiche les écrans et les composants réutilisables. Le gestionnaire délègue l’affichage à `GeneratedPlanning`. Le professeur ouvre `showSessionChangeDialog` depuis son agenda.

Les filtres et la date sélectionnée appartiennent à leur écran. `setState` suffit pour les mettre à jour sans recréer le reste de l’application. Un `ValueNotifier` expose le profil actif à la racine. La boîte de réception partage un seul abonnement entre les pages étudiantes via `NoticeInbox`. Les données persistantes restent dans les dépôts.

## Du catalogue à la consultation

Supabase Auth restaure la session. La fonction `resolve_current_identity` fournit le profil. Le générateur lit les affectations, les groupes et les salles, puis publie les deux périodes via `replace_generated_plannings`. Les filtres du gestionnaire ne limitent pas la génération. Une année contient deux semestres. Un déplacement temporaire utilise les dates d’origine et de destination. Un changement définitif nécessite la décision du gestionnaire.

## Hors connexion et lectures

La première connexion requiert Internet. Après une synchronisation, le profil, le planning, les changements et les annonces sont disponibles dans le cache de ce compte. La déconnexion explicite ferme la session. Les écritures de planning nécessitent le réseau.

Sur Android, `OfflineStore` stocke chaque liste dans une ligne SQLite associée au compte. La mise à jour du cache local est automatique. Les anciennes préférences sont importées à la lecture. Le Web conserve les préférences du navigateur. Le cache applicatif n’enregistre pas les mots de passe.

Une lecture hors ligne reste sur l’appareil. À la prochaine actualisation ou reconnexion Realtime, le dépôt fusionne les lectures locales et distantes et transmet les identifiants visibles manquants à `mark_timetable_notifications_read`. La clé composée du compte et de l’annonce empêche les doublons. La réception d’une lecture met à jour le compteur sans afficher une deuxième alerte.

## Mise à jour d’une base existante

Une installation neuve applique cinq fichiers dans l’ordre du dossier `supabase/migrations` puis charge le catalogue avec `supabase/seed.sql`. Les fichiers couvrent le schéma, les permissions, la publication, les changements et les notifications.

La base existante conserve ses 39 versions. Utiliser `npm run db:push` depuis la racine pour les mises à jour. Le script détecte le premier numéro historique dans la liste distante et extrait les anciennes migrations du commit `8be1890` dans un dossier temporaire. Il faut un clone Git contenant ce commit. Avec un clone superficiel, exécuter `git fetch --unshallow`. Un appel direct à `supabase db push` sur cette base signale des versions manquantes.

Ajouter les prochaines migrations avec un numéro supérieur à `20261215080000`. Elles seront communes aux deux installations. Le script laisse le fichier Flutter `.env` en place. Une mise à jour ne nécessite ni réinitialisation ni rechargement du seed.

```bash
npm run db:check
npm run db:push -- --dry-run
npm run db:push
```

Vérifier le projet et les migrations proposées avant de valider. Les versions du 15 décembre ajoutent les dates des occurrences, les lectures synchronisées et la possibilité de créer les profils sans mot de passe dans le catalogue. Les comptes Auth existants sont conservés.

Pour créer des comptes de simulation supplémentaires, les scripts Node lisent les variables serveur `DEMO_STUDENT_PASSWORDS` ou `DEMO_PROFESSOR_PASSWORDS`. Chaque valeur est un tableau JSON de chaînes, dans l’ordre des numéros de compte. Garder ces variables et la clé serveur hors du fichier Flutter et du dépôt.

## Vérifications reproductibles

```bash
flutter pub get
flutter analyze
flutter test
(cd frontend && flutter pub get && flutter analyze && flutter test)
bash tool/check_migrations.sh
dart tool/benchmark_timetable.dart
flutter build apk --release --dart-define-from-file=.env
```

Le contrôle SQL utilise un cluster PostgreSQL éphémère via `pg_virtualenv`, simule les fonctions Auth et charge le seed deux fois. Il vérifie les groupes par année, les salles, les deux périodes de chaque enseignant et la lecture répétée d’une annonce, les changements temporaires et la validation par le gestionnaire. Le test Flutter utilise deux fichiers SQLite et un serveur simulé. Pour valider Realtime sur le projet déployé, ouvrir le même compte étudiant sur deux appareils, lire une annonce hors ligne sur le premier et contrôler le compteur du second après reconnexion.

Le benchmark mesure le calcul Dart seul sur 20 filières, 240 enseignants, 72 salles et 1 440 séances. Il contrôle les conflits par période. Il ne mesure ni les transferts réseau ni le cas le plus défavorable de la recherche par retour arrière.

## Rapport

Déclarer l’assistance par IA utilisée pour la refactorisation, la persistance et les tests. Décrire les vérifications réalisées par l’équipe et expliquer les choix de gestion d’état.
