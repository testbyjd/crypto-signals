# Project Progress

Update this file as work is completed. Keep entries short and factual.

## Current stage

**Stage 3 — Complete**

## Stage status

- [x] Stage 0 — Repository and decision lock
- [x] Stage 1 — Complete mobile UI with fixtures
- [x] Stage 2 — Backend domain and admin panel
- [x] Stage 3 — Market tracking and performance engine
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
- Stage 2 market data uses a `MockMarketDataProvider` behind `MarketDataProvider`; live exchange ingestion deferred until a production provider is chosen.
- Admin roles: `SUPER_ADMIN`, `EDITOR`, `VIEWER`. Local admin seed: `admin@crypto-signals.local` / `change_me_local_only` (local only, not for production).
- Published signal price fields are immutable at the model layer; non-price corrections use revisions + `CORRECTION_PUBLISHED` events.
- Performance methodology v1.0: entry midpoint for normalized return; TP1-before-SL = win; same-candle TP1+SL = `AMBIGUOUS`; conservative aggregates count ambiguous as loss.
- Scheduled jobs: `market:ingest-prices` (1m), `market:ingest-candles` (5m), `signals:evaluate` (1m), `performance:rebuild` (hourly).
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

- Added `MarketCandle` model, candle repository, and `MarketDataIngestionService` for scheduled OHLCV/price ingestion.
- Implemented deterministic `SignalLifecycleEvaluator` with entry, target, stop, expiry, and same-candle ambiguity detection.
- Added `SignalRecalculationService`, `PerformanceAggregator`, and `SignalOutcomeClassifier` with decimal-safe normalized returns.
- Automatic lifecycle events use idempotent keys; manual outcome override records admin reason + audit log.
- Extended `performance_snapshots` with triggered count, TP hit rates, return stats, and losing streak.
- Filament admin: manual override, recalculate actions; artisan commands for ingestion, evaluation, and rebuild.
- Comprehensive tests: long/short, spot/futures, multi-target, gaps, expiry, cancellation, ambiguity, idempotent recalculation, exact aggregate fixtures.

## Stage 3 exit checks (2026-08-22)

| Check | Result |
| --- | --- |
| Unit tests: long/short, spot/futures, multi-target, gaps, expiry, cancellation, same-candle ambiguity | PASS (`CandleSequenceAnalyzerTest`, `SignalLifecycleEvaluatorTest`) |
| Recalculation idempotent | PASS (`SignalRecalculationTest`) |
| Known fixture scenarios produce exact expected results | PASS (`PerformanceAggregatorTest` win_rate `0.3333`, normalized returns `2.7642`/`3.8142`/`-2.7642`) |
| Market ingestion | PASS (`MarketDataIngestionTest`) |
| Immutability guards unchanged | PASS (`ImmutablePublishedSignalTest`) |
| Migrations + seeders on clean database | PASS (`migrate:fresh --seed`) |
| API contract tests | PASS (`OpenApiContractTest`, 9 endpoints) |
| Backend PHPUnit suite | PASS (42 tests) |
| Pint lint | PASS |

## Next action

- Begin Stage 4: mobile/API integration, FCM installation registration, notification settings, deep links, and device-data deletion.
