# FSO Emploi du temps

Application mobile et web **Emploi du temps de la faculté**, sujet n°20 du
mini-projet Développement Mobile 2026–2027.

## Objectif

L’application devra permettre aux étudiants de la Faculté des Sciences
d’Oujda de :

- choisir leur filière et leur groupe ;
- consulter leur emploi du temps par jour ou par semaine ;
- voir les changements de salle ;
- recevoir des notifications ;
- consulter le planning hors connexion.

## Lancer le frontend seul

Le dossier [`frontend/`](frontend/README.md) contient l’application Flutter,
avec un mode démonstration activé par défaut. Pour lancer la version Web,
exécutez `flutter run -d chrome` depuis `frontend/`. Pour Android, lancez
`flutter run` ou `flutter build apk` depuis la racine, dont le point d’entrée
charge la même interface.

## Architecture des fichiers

L’architecture respecte les trois couches demandées dans le sujet :
`data`, `domain` et `presentation`.

```text
.
├── assets/
│   └── images/
├── docs/
├── android/
├── lib/main.dart
├── frontend/
│   ├── lib/
│   │   ├── main.dart
│   │   ├── data/
│   │   ├── domain/
│   │   └── presentation/
│   └── test/
├── supabase/
│   ├── migrations/
│   └── seed.sql
└── test/
```

### Rôle des couches

- `presentation/` : écrans, composants et gestion de l’état de l’interface.
- `domain/` : entités, règles métier et contrats indépendants de Flutter.
- `data/` : sources de données et implémentations des repositories.

## Répartition du travail entre quatre personnes

La majorité des tâches est consacrée au frontend. Remplacer les noms
temporaires par les noms réels de l’équipe.

| Membre | Responsabilité | Travail prévu | Part |
|---|---|---|---:|
| **Membre 1** | UI/UX et composants | Maquettes Figma, thème, couleurs, typographie, navigation, écran d’accueil, composants réutilisables et responsive design | 25 % |
| **Membre 2** | Frontend du planning | Écrans jour/semaine, calendrier, filtres filière/groupe, cartes et détails des cours, états vide/chargement/erreur | 25 % |
| **Membre 3** | Frontend annonces et paramètres | Écrans annonces, changements de salle, notifications, paramètres, préférences et accessibilité | 25 % |
| **Membre 4** | Données et intégration | Entités, repositories, SQLite, notifications locales, raccordement aux écrans, tests et génération de l’APK | 25 % |

### Ordre conseillé

1. Le membre 1 prépare les maquettes et les composants communs.
2. Les membres 2 et 3 développent leurs écrans en parallèle.
3. Le membre 4 définit les contrats du domaine et la persistance.
4. Toute l’équipe intègre, teste et corrige l’application.

## Branches Git proposées

```text
main
develop
feature/ui-design-system
feature/timetable-ui
feature/announcements-settings-ui
feature/data-notifications
```

Chaque fonctionnalité doit passer par une pull request vers `develop`. Le
sujet demande au moins **15 commits significatifs**, répartis entre les
membres. Aucune clé API ou mot de passe ne doit être ajouté au dépôt.

## Backend Supabase

Les migrations et données de démarrage sont dans `supabase/`. Le frontend
Flutter utilise encore les données de démonstration et stocke le groupe choisi
avec `shared_preferences`.

Voir [l’état du backend](docs/backend_architecture.md).

## Dates du sujet

| Jalon | Date | Attendu |
|---|---|---|
| Prototype | 04/11/2026 | Navigation et au moins 50 % des fonctionnalités |
| Version bêta | 02/12/2026 | Fonctionnalités, persistance et premiers tests |
| Dépôt final | 01/01/2027 à 00h00 | Code, APK, rapport, vidéo et présentation |

## Auteurs

- Membre 1 — `Nom Prénom`
- Membre 2 — `Nom Prénom`
- Membre 3 — `Nom Prénom`
- Membre 4 — `Nom Prénom`
