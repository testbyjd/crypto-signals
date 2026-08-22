# Project Progress

Update this file as work is completed. Keep entries short and factual.

## Current stage

**Stage 2 — Complete**

## Stage status

- [x] Stage 0 — Repository and decision lock
- [x] Stage 1 — Complete mobile UI with fixtures
- [x] Stage 2 — Backend domain and admin panel
- [ ] Stage 3 — Market tracking and performance engine
- [ ] Stage 4 — Mobile/API integration and notifications
- [ ] Stage 5 — Recovery-release hardening
- [ ] Stage 6 — Final release candidate and Google Play recovery

## Confirmed decisions

- Existing package remains `com.cryptosignals`.
- Android-only recovery release; `targetSdk 36`, `minSdk 26`.
- Monorepo layout: `apps/mobile`, `services/backend`, `contracts/openapi.yaml`, `infra/`.
- Mobile stack: Flutter 3.35.2 / Dart 3.9.0 with Riverpod, GoRouter, SharedPreferences, intl.
- Stage 1 uses local fixture repository only; no backend HTTP calls.
- Fixture scenario switch persisted in Settings (`normal`, `loading`, `error`, `offline`, `stale`, `emptyActive`).
- UI artifacts saved under `artifacts/ui/` via `apps/mobile/tool/capture_ui_screenshots.sh` (labeled PNG placeholders on this machine because headless `toImage` hung; replace with emulator screenshots before owner review).
- Backend stack: Laravel 13.26.1 on PHP 8.4 with PostgreSQL + Redis; Filament 3.3.54 admin panel.
- Local infra defaults via `infra/docker-compose.yml` (PostgreSQL 17, Redis 7).
- Stage 2 market data uses a `MockMarketDataProvider` behind `MarketDataProvider`; live exchange ingestion deferred to Stage 3.
- Admin roles: `SUPER_ADMIN`, `EDITOR`, `VIEWER`. Local admin seed: `admin@crypto-signals.local` / `change_me_local_only` (local only, not for production).
- Published signal price fields are immutable at the model layer; non-price corrections use revisions + `CORRECTION_PUBLISHED` events.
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

- Added domain schema: exchanges, instruments, signals, targets, events, revisions, market snapshots/candles, daily briefs, admin audit logs, performance snapshots.
- Implemented append-only publish workflow with geometry validation, slug generation, lifecycle events, and admin audit logging.
- Added Filament admin (`/admin`) for exchanges, instruments, signals (draft → publish → cancel), and daily briefs.
- Implemented mock market provider + cached snapshots; public read APIs under `/v1` aligned with `contracts/openapi.yaml`.
- Added server-rendered public pages: `/signals/{slug}`, `/performance`, `/legal/{privacy|risk|support}`.
- Seeders load fixture BTC/ETH published signals matching mobile fixture shapes.
- Added tests for immutability, publish workflow, migrations/seeders, and OpenAPI contract validation.

## Stage 2 exit checks (2026-08-22)

| Check | Result |
| --- | --- |
| Migrations + seeders on clean database | PASS (`migrate:fresh --seed`) |
| Published signal values cannot be silently changed | PASS (`ImmutablePublishedSignalTest`) |
| API contract tests | PASS (`OpenApiContractTest`, 9 endpoints) |
| Admin can publish complete fixture signal | PASS (`SignalPublishWorkflowTest`) |
| Backend PHPUnit suite | PASS (16 tests) |
| Pint lint | PASS |

## Next action

- Begin Stage 3: scheduled market ingestion, deterministic performance engine, lifecycle evaluator, and idempotent recalculation tests.
