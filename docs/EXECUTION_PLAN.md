# Execution Plan

Cursor should complete the stages in order. Automated checks are stage exits; owner review is not.

## Stage 0 — Repository and decision lock

Deliverables:

- monorepo structure
- Flutter mobile project using package `com.cryptosignals`
- Laravel backend and admin project
- Docker Compose for PostgreSQL and Redis
- environment templates with no secrets
- CI workflows for mobile and backend checks
- OpenAPI file initialized
- `PROGRESS.md` updated

Exit checks:

- all projects boot locally
- clean database migrations run
- Flutter release configuration can compile a placeholder app
- no secret is committed

## Stage 1 — Complete mobile UI with fixtures

Build all major screens with realistic local fixture data before waiting for backend endpoints:

- onboarding
- Home
- Signals and filters
- Signal detail and timeline
- Performance
- Watchlist
- Settings/legal/data deletion
- offline/loading/error states

Exit checks:

- navigation works end to end
- screen states are testable with fixture switches
- accessibility basics are present
- Flutter analyze and targeted widget tests pass

No owner review is required. Save screenshots in a local `artifacts/ui/` folder for the final review.

## Stage 2 — Backend domain and admin panel

Deliverables:

- admin authentication and roles
- instruments, exchanges, signals, targets, revisions, and events
- signal publish workflow
- append-only lifecycle
- daily brief management
- market provider interface
- cached market snapshots
- public read APIs
- public signal/performance pages

Exit checks:

- migrations and seeders work on a clean database
- published signal values cannot be silently changed
- API contract tests pass
- admin can publish a complete fixture signal

## Stage 3 — Market tracking and performance engine

Deliverables:

- scheduled OHLCV/price ingestion
- entry, target, stop, expiry, and ambiguity detection
- deterministic result calculation
- automatic lifecycle events
- manual override with reason
- performance aggregates by date range

Exit checks:

- unit tests cover long/short, spot/futures, multi-target, gaps, expiry, cancellation, and same-candle ambiguity
- recalculation is idempotent
- known fixture scenarios produce exact expected results

This stage receives deeper automated testing because incorrect performance destroys the product’s credibility.

## Stage 4 — Mobile/API integration and notifications

Deliverables:

- repository/API integration
- local cache
- FCM installation registration
- notification settings and quiet hours
- deep links
- device-data deletion endpoint/control
- service-delay handling

Exit checks:

- app operates after fresh install and upgrade-style install
- push deep links open the correct destination
- revoked permission is handled cleanly
- cached read experience works offline

## Stage 5 — Recovery-release hardening

Deliverables:

- final legal screens wired to public URLs
- privacy behavior matched to implementation
- no unused permissions or SDKs
- final icon/splash/store assets placeholders replaced
- release signing configuration prepared without committing keys
- production environment deployment
- backup and restore procedure

Exit checks:

- mobile and backend test suites pass
- release AAB builds with target API 36
- dependency and secret scan passes
- API health checks pass
- app has no account, ad, billing, wallet, or exchange-key code paths

## Stage 6 — Final release candidate and Google Play recovery

This is the only planned full owner review.

Deliverables:

- signed release candidate
- final store listing text and screenshots
- final privacy policy and risk disclosure
- completed Data Safety worksheet
- proposed Financial Features declaration
- internal-track validation and Play pre-launch report results
- production rollout plan

Required human actions:

- confirm legal/entity/contact placeholders
- resolve the Play account type requirement
- provide signing/upload access
- approve the final release candidate
- complete or approve Play Console declarations

After approval:

1. Upload to internal track.
2. Fix real device/pre-launch failures.
3. Submit one complete policy-compliant production update to restore the listing.
4. Do not submit repeated speculative builds.

## Post-release stabilization

For the first 30 days:

- fix crashes and broken data urgently
- monitor notification delivery and API health
- respond to legitimate reviews
- do not add monetization or major scope
- trigger Google’s in-app review flow only after genuine engagement, never based on whether a user says they are happy

After stability is proven, plan V1.1 separately.
