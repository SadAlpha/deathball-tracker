#!/usr/bin/env bash
# Cria um Postgres temporário, aplica migrações e seeds, roda os testes SQL e apaga tudo.
# Uso: bash scripts/test-db.sh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PGBIN="${PGBIN:-/usr/lib/postgresql/16/bin}"
PORT="${PGPORT_TEST:-54329}"
WORK="$(mktemp -d /tmp/dbt-test-XXXX)"
DATA="$WORK/data"

as_pg() {
  if [ "$(id -u)" = "0" ]; then su postgres -s /bin/bash -c "$*"; else bash -c "$*"; fi
}

cleanup() {
  as_pg "'$PGBIN/pg_ctl' -D '$DATA' -m immediate stop" >/dev/null 2>&1 || true
  rm -rf "$WORK"
}
trap cleanup EXIT

chmod 777 "$WORK"
as_pg "'$PGBIN/initdb' -D '$DATA' -U postgres -A trust -E UTF8 --locale=C.UTF-8" >/dev/null
as_pg "'$PGBIN/pg_ctl' -D '$DATA' -o '-p $PORT -k $WORK -c listen_addresses=' -l '$WORK/pg.log' -w start" >/dev/null

PSQL=(psql -h "$WORK" -p "$PORT" -U postgres -v ON_ERROR_STOP=1 -q -X)
"${PSQL[@]}" -c "create database dbt;" >/dev/null

run_dir() {
  local dir="$1"
  for f in "$dir"/*.sql; do
    [ -e "$f" ] || continue
    "${PSQL[@]}" -d dbt -f "$f" >/dev/null
  done
}

echo "→ simulação do Supabase (só local)"; run_dir "$ROOT/db/local"
echo "→ migrações"; run_dir "$ROOT/db/migrations"
echo "→ dados iniciais"; run_dir "$ROOT/db/seed"

echo "→ testes"
fail=0
for f in "$ROOT"/db/tests/*.sql; do
  name="$(basename "$f")"
  if out=$("${PSQL[@]}" -d dbt -f "$f" 2>&1); then
    echo "  ok    $name"
    [ -n "$out" ] && echo "$out" | sed 's/^/        /'
  else
    echo "  FALHOU $name"
    echo "$out" | sed 's/^/        /'
    fail=1
  fi
done
exit $fail
