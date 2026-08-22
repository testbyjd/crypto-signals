#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
ENV_FILE="${ROOT_DIR}/infra/.env.production"
if [[ ! -f "${ENV_FILE}" ]]; then
  ENV_FILE="${ROOT_DIR}/infra/.env.example"
fi

# shellcheck disable=SC1090
set -a
source "${ENV_FILE}"
set +a

BACKUP_DIR="${ROOT_DIR}/infra/backups"
mkdir -p "${BACKUP_DIR}"
STAMP="$(date -u +%Y%m%d_%H%M%S)"
OUT="${BACKUP_DIR}/crypto_signals_${STAMP}.dump"
KEEP="${BACKUP_KEEP:-14}"

COMPOSE=(docker compose -f "${ROOT_DIR}/infra/docker-compose.yml")
if [[ -f "${ROOT_DIR}/infra/docker-compose.prod.yml" && -f "${ROOT_DIR}/infra/.env.production" ]]; then
  COMPOSE+=(-f "${ROOT_DIR}/infra/docker-compose.prod.yml" --env-file "${ROOT_DIR}/infra/.env.production")
fi

"${COMPOSE[@]}" exec -T postgres \
  pg_dump -U "${POSTGRES_USER:-crypto_signals}" -d "${POSTGRES_DB:-crypto_signals}" -Fc \
  > "${OUT}"

echo "Wrote ${OUT}"

ls -1t "${BACKUP_DIR}"/crypto_signals_*.dump 2>/dev/null | tail -n +"$((KEEP + 1))" | xargs -r rm -f
