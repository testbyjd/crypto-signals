# Project Progress

Update this file as work is completed. Keep entries short and factual.

## Current stage

**Stage 5 — Complete**

## Stage status

- [x] Stage 0 — Repository and decision lock
- [x] Stage 1 — Complete mobile UI with fixtures
- [x] Stage 2 — Backend domain and admin panel
- [x] Stage 3 — Market tracking and performance engine
- [x] Stage 4 — Mobile/API integration and notifications
- [x] Stage 5 — Recovery-release hardening
- [ ] Stage 6 — Final release candidate and Google Play recovery

## Confirmed decisions

- Existing package remains `com.cryptosignals`.
- Android-only recovery release; `targetSdk 36`, `minSdk 26`.
- Monorepo layout: `apps/mobile`, `services/backend`, `contracts/openapi.yaml`, `infra/`.
- Mobile stack: Flutter 3.35.2 / Dart 3.9.0 with Riverpod, GoRouter, Dio, Drift, flutter_secure_storage, optional Firebase Messaging, url_launcher for legal URLs.
- Default mobile data source is live API (`http://10.0.2.2:8000/v1` from emulator); fixture layer remains selectable in Settings for preview/tests.
- Fixture scenario switch persisted in Settings when data source is `fixture` (`normal`, `loading`, `error`, `offline`, `stale`, `emptyActive`).
- UI artifacts saved under `artifacts/ui/` via `apps/mobile/tool/capture_ui_screenshots.sh` (labeled PNG placeholders on this machine because headless `toImage` hung; replace with emulator screenshots before owner review).
- Backend stack: Laravel 13.26.1 on PHP 8.4 with PostgreSQL + Redis; Filament 3.3.54 admin panel.
- Local infra defaults via `infra/docker-compose.yml` (PostgreSQL 17, Redis 7); production overlay in `infra/docker-compose.prod.yml` + Nginx TLS template.
- Legal public URLs are configurable via `LEGAL_*` env vars; blank values fall back to `APP_URL/legal/*`.
- Installation inactivity prune: `installations:prune-inactive` daily, default 90 days (`INSTALLATION_INACTIVITY_DAYS`).
- OHLC market data stays behind `MarketDataProvider`; the bundled `development-deterministic` adapter is offline-only, labels every response as development data, and is rejected in production. A real production adapter must be selected explicitly.
- Admin roles: `SUPER_ADMIN`, `EDITOR`, `VIEWER`. Local admin seed: `admin@crypto-signals.local` / `change_me_local_only` (local only, not for production).
- Published signal price fields are immutable at the model layer; non-price corrections use revisions + `CORRECTION_PUBLISHED` events.
- Performance methodology v1.0: entry midpoint for normalized return; TP1-before-SL = win; same-candle TP1+SL = `AMBIGUOUS`; conservative aggregates count ambiguous as loss.
- Scheduled jobs: `market:ingest-prices` (1m), `market:ingest-candles` (5m), `signals:evaluate` (1m), `performance:rebuild` (hourly), `installations:prune-inactive` (daily).
- Installation identity is app-generated UUID with bearer secret; FCM tokens stored encrypted server-side; locale + timezone offset sent on register/touch.
- Firebase push is optional in dev (`FIREBASE_ENABLED=false` default); placeholder config templates are committed, real owner config is gitignored.
- Release signing uses `apps/mobile/android/key.properties` when present; otherwise debug keystore for local AAB smoke only.
- No accounts, ads, billing, wallet, exchange connection, or auto trading in V1.
- Owner position: Impax24 is not a financial adviser and provides no personalised investment advice. Published setups remain truthfully described as general market information and educational analysis, not person-specific recommendations.
- The no-personalised-advice disclosure does not settle the Google Play Financial Features declaration; that declaration remains functionality-based and must be answered truthfully at submission.
- Human review occurs at owner-only blockers and the final release candidate, not every stage.

## Active blockers

- None for development.

## Owner-only release blockers

- legal/entity/contact placeholders (`LEGAL_*`)
- public policy/support domain and live privacy-policy URL
- signing/upload access and next version code
- Personal vs Organization Play account resolution
- production FCM Android configuration (see `OWNER_INPUTS_REQUIRED.md`)
- production API/domain credentials

## Latest completed work (Stage 5)

- Privacy policy + Data Safety worksheet rewritten against real installation/FCM/cache/deletion behavior.
- Public legal HTML pages served from backend; Settings opens configured public URLs via `url_launcher`.
- Configurable `LEGAL_*` URLs/emails; OpenAPI `supportEmail` field added.
- Removed unused `connectivity_plus` and `cupertino_icons`; blocked advertising ID in manifest; FCM-only Firebase kept.
- Branded launcher/splash + Play icon generated from the supplied Impax24 vector artwork.
- Release signing config prepared with `key.properties.example` (no keys committed).
- Production compose/Nginx/Dockerfile templates + backup/restore scripts and docs under `infra/`.
- Dependency/secret scan script: `infra/scripts/stage5_dependency_and_secret_scan.sh`.

## Stage 5 exit checks (2026-08-22)

| Check | Result |
| --- | --- |
| Mobile Flutter analyze | PASS |
| Mobile Flutter tests | PASS (19 tests) |
| Backend PHPUnit suite | PASS (52 tests) |
| Backend Pint | PASS |
| Immutable published signal tests | PASS (5 tests) |
| OpenAPI contract tests | PASS (14) |
| Release AAB build (`targetSdk` 36) | PASS (`app-release.aab`, merged manifest `targetSdkVersion=36`) |
| Dependency and secret scan | PASS |
| API health `/v1/health` + `/up` + `/legal/privacy` | PASS |
| No account/ad/billing/wallet/exchange-key code paths in mobile lib | PASS |

## Privacy mismatches found during Stage 5 audit

| Finding | Resolution |
| --- | --- |
| Privacy draft claimed locale/timezone collection, but the app did not send them | App now sends locale + UTC offset on register/touch; docs match |
| Privacy draft claimed inactivity deletion, but no prune job existed | Added `installations:prune-inactive` (daily, default 90 days) |
| Settings legal screen showed Stage 1 placeholder text instead of opening public URLs | Wired to API legal URLs via external browser |
| `supportEmail` was incorrectly mapped from `supportUrl` | Separate `supportEmail` field in API + OpenAPI + mobile model |
| Unused `connectivity_plus` pulled `ACCESS_NETWORK_STATE` unnecessarily | Package removed; remaining `ACCESS_NETWORK_STATE` comes from Firebase/Play services for FCM and is documented |
| Owner legal placeholders still in HTML | Expected — not a code blocker; listed in `OWNER_INPUTS_REQUIRED.md` |

## Permission / SDK removals

| Removed | Why |
| --- | --- |
| `connectivity_plus` | Declared in pubspec but never imported; only added `ACCESS_NETWORK_STATE` |
| `cupertino_icons` | Never used (Material icons only) |

Kept: `firebase_core` / `firebase_messaging` (push), `permission_handler` (notification permission when Firebase disabled).

## Next action

- Begin Stage 6 only when owner supplies legal/signing/FCM production inputs: final release candidate, store listing, Data Safety/Financial Features declarations, internal-track validation. Do not submit speculative Play updates.

## Stage 4 notes (retained)

Stage 4 defects fixed during API verification: home ticker duplicate symbols; unsigned gain formatting treated as loss.

## UI redesign correction pass (2026-08-23)

- Reworked Home, Signals, Signal detail, Performance, and Watchlist around the supplied Impax24 brand and the correction pack.
- Brand tokens: teal `#2FC4C2`, magenta `#C84FA5`, positive `#42D99C`, negative `#FF6875`, caution `#F4BE55`, background `#070B12`, and surface `#0E1621`.
- Text and semantic token pairs were checked at WCAG AA contrast; selected teal/magenta controls use dark `#070B12` labels.
- Positive/negative states retain explicit signs, arrows, labels, and icons; magenta is brand emphasis only and is never used for loss/short/stop semantics.
- Signal detail charts use an in-repository `CustomPainter`; no chart/runtime/telemetry dependency was added.
- The live signal-detail API has no separate current-price field. The UI labels the latest recorded lifecycle price honestly; Spot/Futures performance now comes from canonical API aggregates rather than inference from recent rows.
- Launcher, splash, in-app, and Play icon assets are rendered from `brand/source_logo.ai`; the legacy placeholder store artwork was removed.

## OHLC market-data pass (2026-08-23)

- Added signal-scoped `GET /v1/signals/{publicSlug}/candles` with OHLCV strings, configurable provider request timeout, fresh/stale caching, freshness/source metadata, and explicit range-completeness/gap metadata.
- Provider candle batches are boundary/decimal/OHLCV validated. Missing candles remain absent; no interpolation or substitution is performed.
- Signal Detail uses an interactive in-repository `CustomPainter` candlestick/volume chart with entry, every target, stop, last candle price, and lifecycle timestamps. The setup-level diagram remains the visibly labelled unavailable/incomplete fallback.
- No mobile chart dependency or telemetry SDK was added.
- Backend Pint and PHPUnit pass (67 tests, 64 passed, 3 skipped, 233 assertions). Flutter/Dart commands were intentionally not run in this sandbox per owner instruction.

## Performance market-type pass (2026-08-23)

- The headline, Spot, and Futures aggregates now share one range-scoped aggregation path for metrics, outcome distribution, and closed records used by performance curves.
- Market type is derived from each published signal's instrument. Genuinely unclassified legacy records remain in the overall aggregate, are reported separately, and are excluded from both market segments without a fallback classification.
- Each segment carries its own date bounds, sample counts, ambiguous count, methodology version, API-served exclusions note, and a minimum-completed-setups threshold.
- The minimum is 5 decided setups (wins plus headline losses, with ambiguous counted once as a conservative loss). Smaller segments are explicitly labelled `Insufficient data`; counts remain visible.
- All four ranges now rebuild `ALL`, `SPOT`, and `FUTURES` snapshots, including all-time segment snapshots.
- The mobile Performance screen uses the API segment contract for a compact Spot/Futures comparison and preserves explicit semantic win/loss labels at the 1.6x app text-scale clamp.
- Backend PHPUnit passes (73 tests: 70 passed, 3 skipped; 305 assertions). Backend Pint `--test` passes. Flutter/Dart commands were intentionally not run per owner instruction.

## Financial disclaimer pass (2026-08-24)

- Added one canonical backend disclaimer covering adviser status, non-personalised analysis, person-specific recommendations, adviser/fiduciary relationships, user responsibility, independent professional advice, and past performance.
- The legal-content, signal-detail, and performance APIs serve the canonical wording; mobile advice-sensitive surfaces render those API values without embedding the release wording in mobile code.
- Onboarding, Home, Signals, Signal Detail, Performance, and the Settings legal section carry the notice. Public signal, performance, privacy, risk, and support pages carry it through the shared layout.
- Existing crypto-risk disclosure and the API-served performance exclusions note remain in place. The store draft preserves the distinction between disclosure language and the functionality-based Play Console declaration.
- Backend PHPUnit passes (96 tests: 92 passed, 4 skipped; 476 assertions). Backend Pint `--test` passes. Flutter/Dart commands were intentionally not run per owner instruction.

## Simplicity correction pass (2026-08-24)

- Kept commit `2721ff9` as the visual baseline; no new redesign was introduced.
- Home and Signals cards now show one compact exchange, market type, and timeframe line, and expose market type/timeframe in their semantic labels.
- Home renders the latest active signal plus at most two additional active signals before Market Pulse; the remaining feed stays behind `View all`.
- Watchlist Add Pair now reads the backend-enabled, classified instrument catalogue from `GET /v1/markets/instruments`, with the last successful API response as its offline device-cache fallback. Fixture instruments remain limited to tests and explicit fixture mode.
- Fresh actual-build screenshots for Home, Signals, Signal Detail Overview/Chart, Performance, Watchlist, Filters, and expanded market insights are stored under `img/evidence/correction-pass/` for exact 360x800 and 412x915 logical viewports.
- Flutter analyze passes with no issues. The complete Flutter suite passes (41 tests), including focused overflow (2 tests) and accessibility (7 tests) runs.
- Backend PHPUnit passes (98 tests: 94 passed, 4 skipped; 492 assertions). Backend Pint `--test` passes.
- Release AAB smoke build passes at `apps/mobile/build/app/outputs/bundle/release/app-release.aab` (SHA-256 `73cff6307a0e8e0360c2eceddaea623e2491b984ee610d07717e6a9ea741230c`).
