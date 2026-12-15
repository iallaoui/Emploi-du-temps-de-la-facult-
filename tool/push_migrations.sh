#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

# Isoler le CLI du .env JSON de Flutter.
workdir=$(mktemp -d)
trap 'rm -rf "$workdir"' EXIT
db="$workdir/supabase"
mkdir "$db"
ln -s "$PWD/supabase/.temp" "$db/.temp"
ln -s "$PWD/supabase/seed.sql" "$db/seed.sql"
cli=(npx supabase --workdir "$workdir")

# Une base déjà déployée conserve ses numéros de version historiques.
# Les migrations ajoutées après le regroupement sont communes aux deux parcours.
history=$("${cli[@]}" migration list --remote)
if [[ "$history" == *20261201120000* ]]; then
  echo "Base existante : historique avant regroupement."
  git archive 8be1890f87c5323131a0f75143c66ae6caa4dda1 supabase/migrations | tar -x -C "$workdir"
  for file in supabase/migrations/*.sql; do
    version=$(basename "$file")
    if [[ ${version%%_*} > 20261215080000 ]]; then cp "$file" "$db/migrations/"; fi
  done
else
  ln -s "$PWD/supabase/migrations" "$db/migrations"
fi
"${cli[@]}" db push --remote "$@"
