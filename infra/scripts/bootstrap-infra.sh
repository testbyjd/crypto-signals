#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
COMPOSE_FILE="${ROOT_DIR}/infra/docker-compose.yml"

if ! command -v docker >/dev/null 2>&1; then
  echo "Docker is not installed. Use local PostgreSQL/Redis or install Docker Desktop."
  exit 1
fi

docker compose -f "${COMPOSE_FILE}" --env-file "${ROOT_DIR}/infra/.env.example" up -d
echo "PostgreSQL and Redis are starting via Docker Compose."
