#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")/.."

# Isoler la CLI du fichier JSON .env de Flutter sans le déplacer.
workdir=$(mktemp -d)
trap 'rm -f "$workdir/supabase"; rmdir "$workdir"' EXIT
ln -s "$PWD/supabase" "$workdir/supabase"
npx supabase db push --workdir "$workdir" --remote "$@"
