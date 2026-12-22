# Emploi du temps de la Faculté des Sciences d’Oujda

**Université Mohammed Premier · Développement mobile · Sujet n° 20 · 2026–2027**

Application Flutter pour **Android et le Web**. Le gestionnaire publie les emplois du temps des filières INFO et SMA. Chaque enseignant retrouve ses séances et chaque étudiant consulte les cours et les changements qui le concernent.

[**Télécharger l’APK Android**](apk/Emploi-UMP-lecture-auto.apk?raw=true) · [Rapport](docs/Rapport-FSO.pdf) · [Cahier des charges](docs/Cahier-des-charges-FSO.pdf) · [Diagrammes UML](docs/Conception-UML-FSO.pdf) · [UML détaillée](docs/Conception-UML-FSO-detaillee.pdf) · [Architecture](docs/Architecture-FSO.md)

## Essayer les trois espaces

Installez l’APK sur Android et connectez-vous à Internet pour la première connexion. Saisissez l’identifiant dans le champ **Email ou identifiant**. L’application ouvre automatiquement l’espace associé au compte.

| Rôle | Identifiant | Parcours à essayer |
|---|---|---|
| Étudiant | `26000001` | Ouvrir **Emploi du temps**, comparer les vues Jour et Semaine, puis toucher la cloche pour lire les annonces. |
| Enseignant | `enseignant01@faculte.demo` | Dans l’agenda ouvert à la connexion, choisir **Modifier la séance** et consulter les salles disponibles pour un autre jour. |
| Gestionnaire | `admin@faculte.demo` | Filtrer le planning par filière et semestre, puis ouvrir **Demandes** pour consulter les changements en attente. |

Ces comptes sont réservés à la démonstration. Les mots de passe sont communiqués séparément à l’enseignant. Déconnectez-vous avant de changer de compte.

> [!IMPORTANT]
> La démonstration utilise une base partagée. Pour explorer les écrans sans modifier le planning des autres utilisateurs, fermez le formulaire sans confirmer et évitez de relancer la génération.

### Comprendre le calendrier

L’étudiant `26000001` appartient au groupe **INFO-G1** de première année. Sélectionnez décembre 2026 pour consulter le S1, puis mars 2027 pour retrouver le S2 avec le même compte. Le compte `26000002` permet de comparer les TD et TP du groupe **INFO-G2** avec les cours communs aux deux groupes.

| Année d’études | Septembre à décembre | Février à juin |
|---|---|---|
| 1ʳᵉ année | S1 | S2 |
| 2ᵉ année | S3 | S4 |
| 3ᵉ année | S5 | S6 |

Janvier est réservé aux examens. Le calendrier se termine le 31 juillet, sans séances en juillet.

### Suivre une modification

- **Déplacement temporaire** — L’enseignant confirme le changement. Pour l’occurrence concernée, l’ancien créneau apparaît en gris et le nouveau en rouge. Les autres semaines conservent leur horaire habituel.
- **Annulation ponctuelle** — Une seule séance est annulée. Si elle a déjà commencé, la prochaine occurrence est concernée.
- **Changement définitif** — Le gestionnaire accepte ou refuse la demande. Le planning récurrent change uniquement après validation.

Les étudiants concernés reçoivent une annonce lorsque le changement prend effet. Ouvrir **Annonces** marque les notifications reçues comme lues et remet le compteur à zéro.

## Lancer le projet depuis les sources

Installez Flutter avec Dart 3.11 ou une version 3.x plus récente compatible. À la racine du projet, créez le fichier `.env` en suivant le [guide de configuration Flutter](frontend/README.md). Il contient l’URL et la clé publique du projet Supabase.

**Démarrer sur Chrome** avec un port fixe

```bash
flutter pub get
flutter run -d chrome --web-port=8080 --dart-define-from-file=.env
```

**Construire l’APK** avec le SDK Android installé

```bash
flutter pub get
flutter build apk --release --dart-define-from-file=.env
```

Flutter produit le fichier `build/app/outputs/flutter-apk/app-release.apk`.

## Architecture du code

Le service principal de l’université gère les comptes et les données de scolarité. Pour la démonstration, **Supabase Auth** et les tables de simulation reproduisent ce service. Après connexion, la fonction `resolve_current_identity()` renvoie le profil et le rôle. Le sous-service utilise ces données pour gérer les plannings, les demandes et les annonces.

### Organisation du dépôt

Le point d’entrée [lib/main.dart](lib/main.dart) délègue le démarrage à [frontend/lib/main.dart](frontend/lib/main.dart). Ce dernier initialise le calendrier en français et Supabase, restaure la session et choisit l’écran d’accueil selon le rôle.

```text
frontend/
├── lib/
│   ├── main.dart                 Démarrage et contrôle des routes
│   ├── presentation/
│   │   ├── pages/                Écrans étudiant, enseignant et gestionnaire
│   │   └── widgets/              Calendrier, cartes, formulaires et notifications
│   ├── domain/
│   │   ├── entities/             Séances, salles, groupes et créneaux
│   │   └── usecases/             Génération et calcul des séances par date
│   └── data/
│       ├── auth/                 Connexion et restauration du profil
│       ├── supabase_client.dart
│       ├── supabase_timetable_repository.dart
│       ├── notification_repository.dart
│       └── offline_store.dart
└── test/                         Tests du domaine, des écrans et du mode hors ligne
supabase/
├── migrations/                   Schéma, droits d’accès et fonctions SQL
└── seed.sql                      Données de scolarité simulées
scripts/                          Création des comptes de démonstration
tool/                             Tests SQL, déploiement et mesure des performances
```

### Comment les trois couches collaborent

Voici le parcours des données depuis l’ouverture de l’écran de gestion jusqu’à la publication.

1. **Présentation.** La [page de génération](frontend/lib/presentation/pages/timetable_generator_page.dart) demande au dépôt les ressources de toutes les filières. Les filtres de l’écran servent uniquement à consulter le résultat.
2. **Données.** La méthode `generatorData()` du [dépôt des plannings](frontend/lib/data/supabase_timetable_repository.dart) lit les affectations, les volumes horaires, les groupes et les salles dans Supabase. Elle les convertit en [objets Dart](frontend/lib/domain/entities/weekly_timetable.dart) utilisables sans connexion à la base.
3. **Domaine.** Au clic sur **Générer le planning**, Flutter lance le calcul en Dart avec `compute(generatePeriods, …)`. [generatePeriods](frontend/lib/domain/usecases/generate_periods.dart) regroupe toutes les filières par période, S1/S3/S5 puis S2/S4/S6. Pour chacune, [generateTimetable](frontend/lib/domain/usecases/generate_timetable.dart) effectue une recherche en profondeur avec retour arrière. Si un choix bloque la suite, le moteur libère la salle, l’enseignant et les groupes avant d’essayer un autre créneau.
4. **Publication.** Si les deux périodes sont complètes, le dépôt envoie les séances à `replace_generated_plannings`. Cette fonction PostgreSQL vérifie le rôle du gestionnaire et remplace ses deux plannings dans une seule transaction. Si le calcul échoue, le planning publié reste disponible.

Les trois espaces utilisent [occurrencesOn](frontend/lib/domain/usecases/calendar_occurrences.dart) pour déterminer les séances d’une date précise. Cette fonction applique les déplacements temporaires et les annulations à la semaine concernée.

### État, notifications et mode hors ligne

Les pages utilisent `setState` pour les choix locaux, comme la date et les filtres. Le [dépôt d’authentification](frontend/lib/data/auth/demo_auth_repository.dart) partage le profil actif via un `ValueNotifier`. À la racine, un `ValueListenableBuilder` active [StudentNotifications](frontend/lib/presentation/widgets/student_notifications.dart) pour le compte étudiant. La cloche et le compteur restent ainsi synchronisés pendant la navigation.

À la première connexion avec Internet, l’application enregistre automatiquement le profil, le planning et, pour les étudiants, les annonces. Attendez la confirmation de l’enregistrement avant de couper Internet. Vous pouvez ensuite fermer et rouvrir l’application sans réseau, même si vous n’avez pas encore ouvert votre planning. Le bouton **Déconnexion** ferme la session et une nouvelle connexion nécessite Internet.

Les séances et les annonces déjà synchronisées sont conservées dans **SQLite** sur Android et dans **SharedPreferences** sur le Web. Les nouvelles annonces et les modifications arrivent au retour du réseau.

## Vérifications et déploiement

Depuis la racine, lancez les tests Flutter du sous-service.

```bash
cd frontend
flutter pub get
flutter analyze
flutter test
```

Pour tester les migrations localement ou prévisualiser une mise à jour de la base existante, suivez le [guide de déploiement](docs/Architecture-FSO.md). Le script `npm run db:push -- --dry-run` tient compte de l’historique des migrations.

Les sources modifiables du [cahier des charges Word](docs/Cahier-des-charges-FSO.docx) et des [diagrammes PlantUML](docs/Conception-UML-FSO.puml) sont dans le dossier [docs](docs/).

## Dates du sujet

| Jalon | Date | Attendu |
|---|---|---|
| Prototype | 04/11/2026 | Navigation et au moins 50 % des fonctionnalités |
| Version bêta | 02/12/2026 | Fonctionnalités, persistance et premiers tests |
| Dépôt final | 01/01/2027 à 00h00 | Code, APK, rapport, vidéo et présentation |

## Équipe

- Mohammad El Jamali — conception UML et composants Flutter
- Fayssal Rahhaoui — interfaces et parcours utilisateurs
- Imran Allaoui — génération, données et intégration Supabase
