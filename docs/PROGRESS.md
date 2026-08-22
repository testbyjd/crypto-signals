# Project Progress

Update this file as work is completed. Keep entries short and factual.

## Current stage

**Stage 0 — Complete**

## Stage status

- [x] Stage 0 — Repository and decision lock
- [ ] Stage 1 — Complete mobile UI with fixtures
- [ ] Stage 2 — Backend domain and admin panel
- [ ] Stage 3 — Market tracking and performance engine
- [ ] Stage 4 — Mobile/API integration and notifications
- [ ] Stage 5 — Recovery-release hardening
- [ ] Stage 6 — Final release candidate and Google Play recovery

## Confirmed decisions

- Existing package remains `com.cryptosignals`.
- Android-only recovery release; `targetSdk 36`, `minSdk 26`.
- Monorepo layout: `apps/mobile`, `services/backend`, `contracts/openapi.yaml`, `infra/`.
- Mobile stack bootstrap: Flutter 3.35.2 / Dart 3.9.0 (placeholder app only in Stage 0).
- Backend stack bootstrap: Laravel 13.26.1 on PHP 8.4 with PostgreSQL + Redis configuration.
- Local infra defaults via `infra/docker-compose.yml` (PostgreSQL 17, Redis 7).
- No accounts, ads, billing, wallet, exchange connection, or auto trading in V1.
- Human review occurs at owner-only blockers and the final release candidate, not every stage.

## Active blockers

- None for development.

## Owner-only release blockers

- legal/entity/contact placeholders
- public policy/support domain
- signing/upload access and next version code
- Personal vs Organization Play account resolution
- production FCM/API credentials

## Latest completed work

- Monorepo scaffold created per `TECHNICAL_ARCHITECTURE.md`.
- Flutter Android app bootstrapped with package `com.cryptosignals` and placeholder UI.
- Laravel backend bootstrapped with `/v1/health` and `/v1/bootstrap` stub routes.
- Docker Compose, env templates, OpenAPI contract seed, and CI workflows added.
- Stage 0 exit checks executed locally (see below).

## Stage 0 exit checks (2026-08-22)

| Check | Result |
| --- | --- |
| Flutter analyze | PASS |
| Flutter tests | PASS |
| Flutter release APK build (`targetSdk 36`) | PASS |
| Backend PHPUnit | PASS (3 tests) |
| Clean PostgreSQL migrations (`migrate:fresh`) | PASS on `crypto_signals_local` |
| Backend artisan boot / route registration | PASS |
| Secret scan on tracked files | PASS (no `.env` tracked; placeholders only) |
| Docker Compose present | PASS (YAML valid; Docker CLI not installed on this machine) |

## Next action

- Begin Stage 1: complete mobile UI with local fixtures for all major screens.
