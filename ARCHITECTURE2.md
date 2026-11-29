# Architecture en couches – Application « Emploi du temps »

Ce document présente l'organisation du code du projet en **trois couches** : `presentation/`, `domain/` et `data/`. Il est indépendant du langage choisi (Flutter, Kotlin, Java, JavaScript, etc.). Les noms de fichiers ci-dessous sont donnés sans extension : adaptez-les à votre technologie.

---

## 1. Pourquoi une architecture en couches ?

- **Séparer les responsabilités** : l'écran ne connaît pas la base de données, et la base de données ne connaît pas l'écran.
- **Travailler à plusieurs sans se gêner** : chaque membre du groupe peut prendre une couche ou une fonctionnalité.
- **Tester plus facilement** : les règles métier (domain) se testent sans interface ni base de données.
- **Changer de technologie sans tout réécrire** : on peut remplacer la source de données (API, Firebase, SQLite) sans toucher aux écrans.

---

## 2. Vue d'ensemble

```
┌───────────────────────────────────────────────┐
│                PRESENTATION                   │
│   écrans, composants graphiques, viewmodels   │
│   (ce que l'utilisateur voit et touche)       │
└───────────────────────┬───────────────────────┘
                        │ appelle
                        ▼
┌───────────────────────────────────────────────┐
│                   DOMAIN                      │
│   entités, cas d'utilisation, interfaces      │
│   des repositories (règles métier pures)      │
└───────────────────────▲───────────────────────┘
                        │ implémente
┌───────────────────────┴───────────────────────┐
│                    DATA                       │
│   modèles, sources de données, repositories   │
│   (base de données, API, notifications)       │
└───────────────────────────────────────────────┘
```

**Règle de dépendance :** `presentation` et `data` dépendent de `domain`. `domain` ne dépend de **rien** (ni de l'interface, ni de la base de données). `presentation` ne parle jamais directement à `data`.

---

## 3. Arborescence proposée

```
emploi-du-temps/
├── docs/                              # PDF et images des diagrammes UML
├── src/
│   ├── presentation/                  # Couche 1 : interface utilisateur
│   │   ├── pages/
│   │   │   ├── login_page                 # étudiant : n° étudiant + date de naissance ; professeur / admin : login + mot de passe
│   │   │   ├── choix_profil_page          # filière, semestre, groupe
│   │   │   ├── emploi_du_temps_page       # vue Jour / vue Semaine
│   │   │   ├── notifications_page         # liste des alertes reçues
│   │   │   ├── professeur/
│   │   │   │   ├── mes_seances_page           # séances du professeur connecté
│   │   │   │   └── modifier_seance_page       # annuler ou modifier sa séance (salle, horaire)
│   │   │   └── admin/
│   │   │       ├── gestion_seances_page   # ajouter / modifier une séance
│   │   │       ├── changer_salle_page     # changement de salle + alerte
│   │   │       └── modifications_professeurs_page  # notifications reçues + mise à jour de l'emploi du temps
│   │   ├── viewmodels/                # état de l'écran, appelle les cas d'utilisation
│   │   │   ├── auth_viewmodel
│   │   │   ├── profil_viewmodel
│   │   │   ├── emploi_du_temps_viewmodel
│   │   │   ├── notifications_viewmodel
│   │   │   ├── professeur_viewmodel
│   │   │   └── admin_viewmodel
│   │   ├── navigation/
│   │   │   └── garde_authentification     # redirige vers login_page s'il n'y a pas de session
│   │   └── widgets/                   # composants réutilisables
│   │       ├── carte_seance
│   │       ├── selecteur_vue_jour_semaine
│   │       └── badge_notification
│   │
│   ├── domain/                        # Couche 2 : règles métier (cœur de l'app)
│   │   ├── entities/                  # objets du diagramme de classes
│   │   │   ├── utilisateur            # (abstraite)
│   │   │   ├── etudiant
│   │   │   ├── professeur
│   │   │   ├── administrateur
│   │   │   ├── filiere
│   │   │   ├── semestre
│   │   │   ├── groupe
│   │   │   ├── seance
│   │   │   ├── salle
│   │   │   ├── notification
│   │   │   └── session                # jeton + date de création
│   │   ├── repositories/              # interfaces (contrats), sans code technique
│   │   │   ├── auth_repository
│   │   │   ├── profil_repository
│   │   │   ├── seance_repository
│   │   │   └── notification_repository
│   │   └── usecases/                  # un fichier = une action de l'utilisateur
│   │       ├── authentifier_etudiant  # numéro d'étudiant + date de naissance
│   │       ├── restaurer_session      # au lancement : session valide ou non ?
│   │       ├── deconnecter
│   │       ├── choisir_profil
│   │       ├── consulter_emploi_du_temps
│   │       ├── recevoir_notification
│   │       ├── ajouter_seance
│   │       ├── modifier_seance
│   │       ├── annuler_seance_professeur       # le professeur annule sa séance
│   │       ├── modifier_seance_professeur      # le professeur change la salle ou l'horaire
│   │       ├── appliquer_modification_professeur   # l'admin met à jour l'emploi du temps
│   │       ├── changer_salle
│   │       └── declencher_alerte
│   │
│   ├── data/                          # Couche 3 : accès aux données
│   │   ├── models/                    # formats de stockage / réseau (DTO)
│   │   │   ├── utilisateur_model
│   │   │   ├── session_model
│   │   │   ├── seance_model
│   │   │   ├── salle_model
│   │   │   └── notification_model
│   │   ├── datasources/
│   │   │   ├── auth_remote_datasource         # vérifie le numéro d'étudiant et la date de naissance
│   │   │   ├── session_local_datasource       # mémorise la session (stockage local sécurisé)
│   │   │   ├── seance_remote_datasource       # API ou base de données en ligne
│   │   │   ├── seance_local_datasource        # cache local (hors-ligne)
│   │   │   └── notification_service           # envoi / réception temps réel
│   │   └── repositories/              # implémentent les interfaces de domain/
│   │       ├── auth_repository_impl
│   │       ├── profil_repository_impl
│   │       ├── seance_repository_impl
│   │       └── notification_repository_impl
│   │
│   └── main                           # point d'entrée : assemble les couches
└── tests/
    ├── domain/                        # tests des cas d'utilisation (sans interface)
    ├── data/
    └── presentation/
```

---

## 4. Rôle de chaque couche

| Couche | Contient | Responsabilité | Ne doit PAS |
|---|---|---|---|
| **presentation/** | Pages, widgets, viewmodels | Afficher les données, recevoir les actions de l'utilisateur (choisir une filière, basculer Jour/Semaine, cliquer sur « Changer la salle »), transmettre aux cas d'utilisation | Contenir des règles métier ni des requêtes à la base de données |
| **domain/** | Entités, interfaces de repositories, cas d'utilisation | Définir **ce que fait** l'application : règles (une salle ne peut pas être occupée deux fois au même créneau), actions métier, structure des objets | Dépendre d'un framework, d'une base de données ou d'un écran |
| **data/** | Modèles, datasources, repositories (implémentations) | Définir **comment** les données sont lues, écrites et envoyées : conversion modèle ↔ entité, accès à la base, notifications en temps réel | Contenir de la logique d'affichage |

---

## 5. Lien avec les diagrammes UML

### 5.1 Cas d'utilisation → fichiers

| Cas d'utilisation (diagramme 1) | Acteur | Cas d'utilisation (`domain/usecases/`) | Écran (`presentation/pages/`) |
|---|---|---|---|
| S'authentifier (numéro d'étudiant + date de naissance) | Étudiant | `authentifier_etudiant`, `restaurer_session` | `login_page` |
| Choisir sa filière / son semestre / son groupe | Étudiant | `choisir_profil` | `choix_profil_page` |
| Consulter l'emploi du temps (Vue jour / Vue semaine) | Étudiant | `consulter_emploi_du_temps` | `emploi_du_temps_page` |
| Recevoir une notification | Étudiant | `recevoir_notification` | `notifications_page` |
| S'authentifier (login + mot de passe) | Professeur, Administrateur / Délégué | `authentifier_etudiant` (même logique, rôle différent), `restaurer_session` | `login_page` |
| Annuler sa séance | Professeur | `annuler_seance_professeur` | `professeur/modifier_seance_page` |
| Modifier sa séance (salle ou horaire) | Professeur | `modifier_seance_professeur` | `professeur/modifier_seance_page` |
| Appliquer la modification du professeur | Administrateur / Délégué | `appliquer_modification_professeur` | `admin/modifications_professeurs_page` |
| Ajouter une séance | Administrateur / Délégué | `ajouter_seance` | `admin/gestion_seances_page` |
| Modifier une séance | Administrateur / Délégué | `modifier_seance` | `admin/gestion_seances_page` |
| Changer une salle (temps réel) | Administrateur / Délégué | `changer_salle` | `admin/changer_salle_page` |
| Déclencher une alerte | Administrateur / Délégué | `declencher_alerte` | `admin/changer_salle_page` |

### 5.2 Diagramme de classes → `domain/entities/`

Chaque classe du diagramme de classes devient une entité : `Utilisateur` (abstraite), `Etudiant`, `Professeur`, `Administrateur`, `Filiere`, `Semestre`, `Groupe`, `Seance`, `Salle`, `Notification` et `Session`. Pour l'étudiant, le **login** est son `numeroEtudiant` et le **mot de passe** est sa `dateNaissance`. Les méthodes du diagramme (par exemple `changerSalle()` et `declencherAlerte()`) deviennent des **cas d'utilisation** ; les entités gardent leurs attributs et leurs règles simples.

### 5.3 Diagramme de séquence → participants

| Participant du diagramme de séquence | Couche / dossier |
|---|---|
| Interface (application) / Interface admin | `presentation/` (pages + viewmodels) |
| Service EmploiDuTemps | `domain/usecases/` + `domain/repositories/` |
| Service Notification | `domain/usecases/declencher_alerte` + `data/datasources/notification_service` |
| Service Authentification | `domain/usecases/authentifier_etudiant` + `data/datasources/auth_remote_datasource` |
| Stockage local (session) | `data/datasources/session_local_datasource` |
| Base de données | `data/datasources/` (remote / local) |

### 5.4 Diagramme d'états-transitions → entité `Seance`

Les états (Planifiée, En cours, Terminée, Annulée) et les transitions (`ajouterSeance()`, `modifierSeance()`, `annuler()`) sont des **règles métier** : elles sont placées dans `domain/entities/seance` et dans les cas d'utilisation, pas dans l'interface.

---

## 6. Authentification (Scénario 0)

Avant d'utiliser l'application ou le site pour la première fois, l'utilisateur doit s'authentifier. Pour l'**étudiant** : **login = numéro d'étudiant**, **mot de passe = date de naissance**. Pour le **professeur** et l'**administrateur / délégué** : un **login** et un **mot de passe**. Ensuite, la session est mémorisée et il utilise l'application librement, sans ressaisir ses informations.

1. **presentation** : au lancement, `garde_authentification` demande à `auth_viewmodel` d'appeler `restaurer_session`.
2. **domain** : `restaurer_session` interroge `auth_repository`.
   - **Session valide** (lancements suivants) → l'étudiant accède directement à l'application.
   - **Aucune session** (première utilisation) → redirection vers `login_page`.
3. **presentation** : l'étudiant saisit son numéro d'étudiant et sa date de naissance ; `auth_viewmodel` appelle `authentifier_etudiant`.
4. **data** : `auth_repository_impl` interroge `auth_remote_datasource`, qui retrouve l'étudiant par son numéro et compare la date de naissance.
   - **Identifiants valides** → une `Session` (jeton) est créée et enregistrée par `session_local_datasource` ; l'étudiant passe à `choix_profil_page`.
   - **Identifiants invalides** → erreur affichée (« numéro ou date incorrects »).

> **Remarques de sécurité** : une date de naissance n'est pas un secret fort. C'est acceptable pour un projet pédagogique, mais il est conseillé de : comparer la date **côté serveur** (jamais dans l'interface), limiter le nombre d'essais (par exemple 5, puis blocage temporaire), ne pas préciser si c'est le numéro ou la date qui est faux et ne jamais enregistrer la date de naissance dans les journaux. Pour le professeur et l'administrateur / délégué, utilisez un vrai mot de passe (pas une date de naissance) : ils ont des droits d'écriture sur l'emploi du temps.

---

## 7. Annulation ou modification par le professeur (Scénario 3)

Le professeur s'authentifie avec son login et son mot de passe, puis peut **annuler** ou **modifier** (salle ou horaire) **ses propres séances**. Les étudiants reçoivent immédiatement une notification, et l'administrateur est prévenu pour mettre à jour l'emploi du temps.

1. **presentation** : dans `professeur/modifier_seance_page`, le professeur choisit une séance et valide l'annulation ou la modification. `professeur_viewmodel` appelle `annuler_seance_professeur` ou `modifier_seance_professeur`.
2. **domain** : le cas d'utilisation vérifie, via `seance_repository`, que la séance appartient bien à ce professeur.
   - **Séance d'un autre professeur** → erreur « action non autorisée ».
   - **Séance du professeur** → le changement est enregistré, puis `declencher_alerte` est appelé.
3. **data** : `seance_repository_impl` enregistre le changement. `notification_repository_impl` récupère les étudiants du groupe et envoie la notification « séance annulée / modifiée » via `notification_service` ; une notification est aussi envoyée à l'administrateur.
4. **presentation (étudiant)** : `notifications_viewmodel` reçoit l'alerte et `emploi_du_temps_page` se rafraîchit.
5. **presentation (admin)** : `admin/modifications_professeurs_page` affiche la notification ; `appliquer_modification_professeur` met à jour l'emploi du temps (nouvelle salle, nouvel horaire ou séance annulée).

> Cette règle (un professeur ne modifie que ses séances) doit aussi être appliquée **côté serveur**, dans les règles de sécurité de la base de données, et pas seulement dans l'interface.

---

## 8. Exemple de flux : changement de salle en temps réel (Scénario 2)

1. **presentation** : l'administrateur choisit une nouvelle salle dans `changer_salle_page` et appuie sur « Valider ». Le `admin_viewmodel` appelle le cas d'utilisation `changer_salle`.
2. **domain** : `changer_salle` demande à `seance_repository` (interface) si la salle est disponible sur ce créneau.
   - **Salle occupée** → le cas d'utilisation renvoie une erreur ; le viewmodel affiche « salle occupée ».
   - **Salle disponible** → il met à jour la séance, puis appelle `declencher_alerte`.
3. **data** : `seance_repository_impl` enregistre le changement via `seance_remote_datasource` (base de données). `notification_repository_impl` récupère les étudiants du groupe et envoie la notification via `notification_service`.
4. **presentation (côté étudiant)** : `notifications_viewmodel` reçoit l'alerte ; `emploi_du_temps_page` se rafraîchit automatiquement et affiche la nouvelle salle.
5. **presentation (côté admin)** : l'administrateur voit la confirmation.

---

## 9. Conventions pour le travail en groupe

- **Une fonctionnalité = un cas d'utilisation** : chaque membre peut prendre un ou plusieurs fichiers de `domain/usecases/` et les écrans associés.
- **Ordre de travail conseillé** : 1) `domain/entities` et `domain/repositories` (en commun, car tout le monde en dépend) ; 2) `data/` et `presentation/` en parallèle.
- **Données factices au début** : le groupe peut écrire une implémentation de repository avec des données en dur (`seance_repository_fake`) pour développer les écrans avant que la base de données soit prête.
- **Nommage** : noms de fichiers en minuscules avec des underscores ; une classe par fichier.
- **Git** : une branche par fonctionnalité (par exemple `feature/changer-salle`), puis une Pull request relue par un autre membre.
- **Tests** : les cas d'utilisation de `domain/` doivent avoir des tests, car ils contiennent les règles les plus importantes (par exemple : identifiants valides, identifiants invalides, session déjà ouverte).
- **Authentification d'abord** : développez `login_page` et `authentifier_etudiant` en premier, car tous les autres écrans en dépendent.

---

## 10. Résumé

| | presentation/ | domain/ | data/ |
|---|---|---|---|
| **Question** | Comment montrer ? | Que faire ? | Où et comment stocker ? |
| **Dépend de** | domain | rien | domain |
| **Exemples** | `emploi_du_temps_page`, `admin_viewmodel` | `seance`, `changer_salle`, `seance_repository` | `seance_model`, `seance_repository_impl` |
