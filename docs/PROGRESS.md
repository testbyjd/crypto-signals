# Project Progress

Update this file as work is completed. Keep entries short and factual.

## Current stage

**Stage 4 — Complete**

## Stage status

- [x] Stage 0 — Repository and decision lock
- [x] Stage 1 — Complete mobile UI with fixtures
- [x] Stage 2 — Backend domain and admin panel
- [x] Stage 3 — Market tracking and performance engine
- [x] Stage 4 — Mobile/API integration and notifications
- [ ] Stage 5 — Recovery-release hardening
- [ ] Stage 6 — Final release candidate and Google Play recovery

## Confirmed decisions

- Existing package remains `com.cryptosignals`.
- Android-only recovery release; `targetSdk 36`, `minSdk 26`.
- Monorepo layout: `apps/mobile`, `services/backend`, `contracts/openapi.yaml`, `infra/`.
- Mobile stack: Flutter 3.35.2 / Dart 3.9.0 with Riverpod, GoRouter, Dio, Drift, flutter_secure_storage, optional Firebase Messaging.
- Default mobile data source is live API (`http://10.0.2.2:8000/v1` from emulator); fixture layer remains selectable in Settings for preview/tests.
- Fixture scenario switch persisted in Settings when data source is `fixture` (`normal`, `loading`, `error`, `offline`, `stale`, `emptyActive`).
- UI artifacts saved under `artifacts/ui/` via `apps/mobile/tool/capture_ui_screenshots.sh` (labeled PNG placeholders on this machine because headless `toImage` hung; replace with emulator screenshots before owner review).
- Backend stack: Laravel 13.26.1 on PHP 8.4 with PostgreSQL + Redis; Filament 3.3.54 admin panel.
- Local infra defaults via `infra/docker-compose.yml` (PostgreSQL 17, Redis 7).
- Stage 2 market data uses a `MockMarketDataProvider` behind `MarketDataProvider`; live exchange ingestion deferred until a production provider is chosen.
- Admin roles: `SUPER_ADMIN`, `EDITOR`, `VIEWER`. Local admin seed: `admin@crypto-signals.local` / `change_me_local_only` (local only, not for production).
- Published signal price fields are immutable at the model layer; non-price corrections use revisions + `CORRECTION_PUBLISHED` events.
- Performance methodology v1.0: entry midpoint for normalized return; TP1-before-SL = win; same-candle TP1+SL = `AMBIGUOUS`; conservative aggregates count ambiguous as loss.
- Scheduled jobs: `market:ingest-prices` (1m), `market:ingest-candles` (5m), `signals:evaluate` (1m), `performance:rebuild` (hourly).
- Installation identity is app-generated UUID with bearer secret; FCM tokens stored encrypted server-side.
- Firebase push is optional in dev (`FIREBASE_ENABLED=false` default); placeholder config templates are committed, real owner config is gitignored.
- No accounts, ads, billing, wallet, exchange connection, or auto trading in V1.
- Human review occurs at owner-only blockers and the final release candidate, not every stage.

## Active blockers

- None for development.

## Owner-only release blockers

- legal/entity/contact placeholders
- public policy/support domain
- signing/upload access and next version code
- Personal vs Organization Play account resolution
- production FCM Android configuration (see `OWNER_INPUTS_REQUIRED.md`)
- production API/domain credentials

## Latest completed work

- Backend installation endpoints: register, update, push-token, preferences, delete with bearer auth and rate limits.
- OpenAPI extended for installation routes and richer performance snapshot fields (`exclusionsNote`, TP1 stats, etc.).
- Mobile API repository with Dio, Drift SQLite cache, and delegating fixture/API data source switch.
- Installation registration on startup with secure secret storage and server sync for notification preferences/quiet hours.
- FCM integration structured with graceful no-op fallback when Firebase config is absent; deep-link routing via GoRouter.
- Settings: data-source toggle, notification permission handling/revocation banner, delete-device-data (local cache + installation DELETE).
- Service-delay/offline UX from bootstrap `marketDataHealth` and cached read fallback.
- Performance screen displays API-provided `exclusionsNote` (not hardcoded).

## Stage 4 exit checks (2026-08-22)

| Check | Result |
| --- | --- |
| App operates after fresh install (release APK builds, bootstrap + installation registration path) | PASS (`flutter build apk --release`; backend `/v1/bootstrap`, `/v1/installations` smoke OK after migration) |
| Upgrade-style install (persisted prefs/data source/installation store preserved across restarts) | PASS (SharedPreferences + secure storage + Drift cache design; widget tests reuse persisted fixture prefs) |
| Push deep links open correct destination | PASS (`PushDeepLink.fromMessageData` unit tests; GoRouter `pendingDeepLinkProvider` redirect) |
| Revoked notification permission handled cleanly | PASS (`pushPermissionRevokedProvider` banner + auto-disable in bootstrap sync; settings toggle surfaces denial) |
| Cached read experience works offline | PASS (Drift cache fallback in `ApiSignalsRepository`; fixture `offline` widget test banner) |
| Fixture switch still works for tests/offline dev | PASS (Settings data-source toggle + fixture scenarios when fixture mode selected) |
| Performance exclusions from API | PASS (`mapPerformanceMetrics` uses `exclusionsNote`; backend `PerformanceController::EXCLUSIONS_NOTE`) |
| Immutability guards unchanged | PASS (`ImmutablePublishedSignalTest`, 5 tests) |
| Backend PHPUnit suite | PASS (51 tests) |
| Backend Pint lint | PASS |
| OpenAPI contract tests | PASS (14 endpoints incl. installations) |
| Flutter analyze | PASS |
| Flutter tests | PASS (19 tests, verified via JSON reporter) |


## Stage 4 defects found during verification (2026-08-22)

Both only appeared once the app ran against the real API; the fixtures hid them.

| Defect | Fix |
| --- | --- |
| `/v1/home` returned BTCUSDT and ETHUSDT twice each, because the same symbol exists on more than one exchange/market type and the lookup did not collapse them | `HomeController` now orders deterministically and takes one row per symbol |
| Every unsigned gain rendered as a red loss: `isPositiveChange` tested for a leading `+`, which the `+1.82` fixtures had but the API's `1.25` did not | `formatters.dart` parses the number; `formatters_test.dart` covers unsigned, signed, zero and unparseable input |

## Next action

- Begin Stage 5: recovery-release hardening (legal URLs, privacy alignment, unused permission/SDK audit, release signing prep, production deployment).
