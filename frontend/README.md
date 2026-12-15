# Application Flutter

Le point d’entrée Android et Web à la racine délègue à `frontend/lib/main.dart`.
Supabase Auth gère la connexion. La fonction `resolve_current_identity` détermine le rôle et le profil.

## Configuration

Créez un fichier `.env` à la racine du dépôt avec les deux valeurs publiques du projet Supabase.

```json
{
  "SUPABASE_URL": "https://votre-projet.supabase.co",
  "SUPABASE_PUBLISHABLE_KEY": "votre-cle-publique"
}
```

Gardez les clés d’administration en dehors du projet Flutter. Lancez les commandes du [README principal](../README.md) depuis la racine.

## Tests locaux depuis le dossier frontend

```bash
flutter pub get
flutter analyze
flutter test
```

Les tests locaux utilisent des données de test. La vérification des événements Realtime et de la publication nécessite un projet Supabase configuré avec les migrations du dépôt.
