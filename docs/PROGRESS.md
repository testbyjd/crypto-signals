# Project Progress

Update this file as work is completed. Keep entries short and factual.

## Current stage

**Stage 1 — Complete**

## Stage status

- [x] Stage 0 — Repository and decision lock
- [x] Stage 1 — Complete mobile UI with fixtures
- [ ] Stage 2 — Backend domain and admin panel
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

- Built complete Stage 1 mobile UI shell: onboarding, Home, Signals + filters, Signal detail + timeline, Performance, Watchlist, Settings/legal/delete-device-data.
- Added dark theme, reusable signal cards, service-status banners, skeleton/error/empty states, and semantic labels for direction/status/prices.
- Added realistic fixture domain models and data for signals, home pulse, performance metrics, watchlist, and legal placeholders.
- Wired GoRouter bottom navigation with onboarding gate and signal detail nested route.
- Added targeted widget tests for navigation, fixture scenarios, accessibility, and signal detail rendering.
- Generated local UI artifacts in `artifacts/ui/`.

## Stage 1 exit checks (2026-08-22)

| Check | Result |
| --- | --- |
| Flutter analyze | PASS |
| Flutter widget tests (Stage 1 targeted) | PASS (9 tests) |
| End-to-end tab navigation | PASS (widget tests) |
| Fixture scenario switches testable | PASS |
| Accessibility basics (semantics on signal cards) | PASS |
| UI artifacts in `artifacts/ui/` | PASS (9 PNG files generated) |

## Next action

- Begin Stage 2: backend domain, admin panel, public read APIs, and append-only signal lifecycle.
