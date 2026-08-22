#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 1 ]]; then
  echo "Usage: $0 path/to/crypto_signals_YYYYMMDD_HHMMSS.dump" >&2
  exit 1
fi

DUMP_FILE="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
if [[ ! -f "${DUMP_FILE}" ]]; then
  echo "Dump not found: ${DUMP_FILE}" >&2
  exit 1
fi

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
ENV_FILE="${ROOT_DIR}/infra/.env.production"
if [[ ! -f "${ENV_FILE}" ]]; then
  ENV_FILE="${ROOT_DIR}/infra/.env.example"
fi

# shellcheck disable=SC1090
set -a
source "${ENV_FILE}"
set +a

COMPOSE=(docker compose -f "${ROOT_DIR}/infra/docker-compose.yml")
if [[ -f "${ROOT_DIR}/infra/docker-compose.prod.yml" && -f "${ROOT_DIR}/infra/.env.production" ]]; then
  COMPOSE+=(-f "${ROOT_DIR}/infra/docker-compose.prod.yml" --env-file "${ROOT_DIR}/infra/.env.production")
fi

echo "Restoring ${DUMP_FILE} into ${POSTGRES_DB:-crypto_signals}..."
"${COMPOSE[@]}" exec -T postgres \
  pg_restore -U "${POSTGRES_USER:-crypto_signals}" -d "${POSTGRES_DB:-crypto_signals}" --clean --if-exists \
  < "${DUMP_FILE}"

echo "Restore finished."
