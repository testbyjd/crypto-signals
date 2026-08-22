# Screenshots

Captured 2026-08-23 from the release APK on an Android emulator (API 36,
1080x2400), running against the local backend with seeded data.

Regenerate: start `infra/docker-compose.yml`, run `php artisan migrate:fresh --seed`
and `php artisan serve --host=0.0.0.0`, then install
`apps/mobile/build/app/outputs/flutter-apk/app-release.apk` on the emulator.

## App — first run

| File | Screen |
| --- | --- |
| `01_onboarding_1.png` | Onboarding 1 — timestamped setups, complete outcome history |
| `02_onboarding_2.png` | Onboarding 2 |
| `03_onboarding_3.png` | Onboarding 3 |

## App — main screens (live API data)

| File | Screen |
| --- | --- |
| `04_home.png` | Home — market state, BTC/ETH pulse, active signals |
| `05_home_scrolled.png` | Home scrolled — daily brief, recent outcomes |
| `06_signals.png` | Signals feed |
| `21_signals_filters.png` | Signals filters |
| `07_signal_detail.png` | Signal detail — setup levels, targets, rationale |
| `08_signal_detail_timeline.png` | Signal detail — lifecycle timeline |
| `09_performance.png` | Performance — metrics with sample counts |
| `10_performance_methodology.png` | Performance — outcome distribution and methodology |
| `11_watchlist.png` | Watchlist — pairs and local price alerts |
| `22_watchlist_add_sheet.png` | Watchlist — add pair sheet |
| `12_settings.png` | Settings — data source, notifications |
| `13_settings_scrolled.png` | Settings — data and privacy, legal links |
| `14_delete_data_dialog.png` | Delete device data confirmation |
| `15_settings_fixture_mode.png` | Settings — fixture data source selected |

## App — non-happy-path states

Reached through Settings, Preview fixture scenario.

| File | State |
| --- | --- |
| `16_home_loading.png` | Loading skeletons |
| `17_home_error.png` | Error with retry |
| `18_home_offline_cached.png` | Offline, serving cached data |
| `19_home_stale_market_data.png` | Stale market data banner |
| `20_home_no_active_signals.png` | No active signals |

## Public web pages

Served by the backend. These are what a Play reviewer opens from the listing
and from the in-app legal links.

| File | Page |
| --- | --- |
| `web/23_web_privacy_policy.png` | `/legal/privacy` |
| `web/24_web_risk_disclosure.png` | `/legal/risk` |
| `web/25_web_support.png` | `/legal/support` |
| `web/26_web_performance.png` | `/performance` |
| `web/27_web_public_signal.png` | `/signals/{slug}` |

The legal pages still show owner placeholders (`[PUBLISH DATE]`,
`[PRIVACY EMAIL]`, `[FINAL LEGAL DEVELOPER / ENTITY NAME]`). These must be
filled before submission — see `docs/OWNER_INPUTS_REQUIRED.md`.
