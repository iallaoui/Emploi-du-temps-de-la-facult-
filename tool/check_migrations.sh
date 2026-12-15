#!/usr/bin/env bash
# Run only in a disposable local PostgreSQL cluster.
set -eu
cd "$(dirname "$0")/.."
args=()
for migration in supabase/migrations/*.sql; do
  args+=(-f "$migration")
done
pg_virtualenv -o wal_level=logical psql -X -q -v ON_ERROR_STOP=1 -c "
  create role anon;
  create role authenticated;
  create schema auth;
  create table auth.users(id uuid primary key);
  create function auth.uid() returns uuid language sql as 'select null::uuid';
  create function auth.jwt() returns jsonb language sql as 'select null::jsonb';
  create publication supabase_realtime;
" "${args[@]}" -f supabase/seed.sql -f supabase/seed.sql \
  -f tool/check_catalog.sql -f tool/check_receipts.sql -f tool/check_changes.sql
printf '%s migrations vérifiées, deux chargements du catalogue et tests de lecture et de changement réussis.\n' "$((${#args[@]} / 2))"
