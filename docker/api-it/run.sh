#!/usr/bin/env bash
# API integration tests: the real API against real Postgres (migrations applied) and PostgREST.
# Needs Docker and uv. Everything is thrown away afterwards, including the throwaway key.
set -euo pipefail
cd "$(dirname "$0")/../.."

KEYDIR="$(mktemp -d)"
trap 'docker compose --profile it down -v >/dev/null 2>&1; rm -rf "$KEYDIR"' EXIT

# A fresh signing key per run, kept outside the repo: nothing secret is ever stored.
uv run --project api python docker/api-it/make_key.py "$KEYDIR"
export PGRST_JWT_SECRET
PGRST_JWT_SECRET="$(cat "$KEYDIR/jwks.json")"

docker compose --profile it up -d --build --wait --force-recreate db
psql_db() { docker compose exec -T db psql -U postgres -d postgres -v ON_ERROR_STOP=1 -q "$@"; }
for f in supabase/migrations/*.sql; do
  psql_db -1 -f "/supabase/migrations/$(basename "$f")" >/dev/null
done
# The two users the tests sign in as (ids match tests/integration/conftest.py).
psql_db -c "insert into auth.users (id, email) values
  ('aaaaaaaa-0000-0000-0000-000000000000', 'alice@example.com'),
  ('bbbbbbbb-0000-0000-0000-000000000000', 'bob@example.com')"

docker compose --profile it up -d postgrest
for _ in $(seq 1 30); do
  curl -s -o /dev/null http://localhost:54331/ && break
  sleep 1
done

cd api
IT_PRIVATE_KEY_FILE="$KEYDIR/private.pem" SUPABASE_REST_URL=http://localhost:54331 \
  uv run pytest -m integration -q tests/integration
