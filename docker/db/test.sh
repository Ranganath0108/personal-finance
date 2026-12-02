#!/usr/bin/env bash
# Start a fresh plain-Postgres database, apply every migration in order, run the pgTAP tests.
# Needs Docker only. The database is thrown away afterwards.
set -euo pipefail
cd "$(dirname "$0")/../.."

trap 'docker compose down -v >/dev/null 2>&1' EXIT
docker compose up -d --build --wait --force-recreate

psql_db() { docker compose exec -T db psql -U postgres -d postgres -v ON_ERROR_STOP=1 -q "$@"; }

for f in supabase/migrations/*.sql; do
  echo "Applying $(basename "$f")"
  psql_db -1 -f "/supabase/migrations/$(basename "$f")"
done

docker compose exec -T db sh -c 'pg_prove -U postgres -d postgres /supabase/tests/database/*.test.sql'
