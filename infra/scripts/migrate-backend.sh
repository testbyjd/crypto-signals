#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
BACKEND_DIR="${ROOT_DIR}/services/backend"

if [[ ! -f "${BACKEND_DIR}/.env" ]]; then
  cp "${BACKEND_DIR}/.env.example" "${BACKEND_DIR}/.env"
  (cd "${BACKEND_DIR}" && php artisan key:generate --ansi)
fi

(cd "${BACKEND_DIR}" && php artisan migrate --force --ansi)
echo "Backend migrations completed."
