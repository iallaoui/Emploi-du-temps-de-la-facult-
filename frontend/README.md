# Frontend autonome

Ce dossier contient une application Flutter Web indépendante du backend
Firebase. L'application démarre directement sur le tableau de bord étudiant.
L'écran de connexion reste disponible comme prototype, sans authentification
réelle. Pour l'ouvrir dans le navigateur, utilisez le chemin `/#/login`.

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
