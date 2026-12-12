#!/usr/bin/env bash
# Junta migrações e dados iniciais num só arquivo para rodar no SQL Editor do Supabase.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p dist
{
  echo "-- Deathball Trading Tracker: instalação completa (migrações + dados iniciais). Gerado por scripts/build-deploy.sh"
  echo "begin;"
  for f in db/migrations/*.sql db/seed/*.sql; do echo; echo "-- ===== $f"; cat "$f"; done
  echo; echo "commit;"
} > dist/deploy.sql
echo "dist/deploy.sql"
