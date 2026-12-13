# Frontend autonome

Ce dossier contient l'application Flutter partagée par le Web et Android, avec
les écrans, le domaine et les sources de données. L'application démarre par
défaut sur le tableau de bord étudiant, avec les données de démonstration.
L'écran de connexion propose les modes Étudiant et Professeur, avec un accueil
distinct pour chaque rôle, mais sans authentification réelle. L'espace
professeur inclut un agenda filtrable par enseignant, basé sur les données de
démonstration. Le générateur utilise l'algorithme intégré et ses données de
démonstration. La page Annonces affiche également des exemples.
La page « Filière & Groupe » mémorise le groupe choisi dans le navigateur et le
précharge dans le planning, le générateur et les annonces. « Mon planning »
permet de consulter les séances par semaine ou par journée, avec un raccourci
« Aujourd’hui »; l’écran de génération reste séparé et accessible depuis cette
page. Le générateur peut filtrer par type de séance. Les annonces peuvent être
filtrées sur le groupe choisi ou affichées toutes. Ouvrez ces pages depuis les
cartes du tableau de bord ou le menu latéral.

Depuis la racine du dépôt, lancez :

```powershell
cd frontend
flutter pub get
flutter run -d chrome
```

Les tests et l'analyse du frontend peuvent aussi être exécutés sans démarrer le
backend :

```powershell
flutter test
flutter analyze
```
