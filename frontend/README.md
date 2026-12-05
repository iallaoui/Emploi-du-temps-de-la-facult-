# Frontend autonome

Ce dossier contient une application Flutter Web indépendante de l'initialisation
Firebase. L'application démarre directement sur le tableau de bord étudiant.
L'écran de connexion reste disponible comme prototype, sans authentification
réelle. Le générateur réutilise l'algorithme du dépôt principal et ses données
de démonstration. La page Annonces affiche également des exemples de démonstration.
La page « Filière & Groupe » mémorise le groupe choisi dans le navigateur et le
précharge dans le générateur et les annonces. Le planning peut être filtré par
jour et par type de séance. Les annonces peuvent être filtrées sur le groupe
choisi ou affichées toutes. Ouvrez ces pages depuis les cartes du tableau de
bord ou le menu latéral.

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
