# Technical Architecture

## 1. Architecture style

Use a small modular monolith, not microservices.

```text
impax24-crypto-signals/
├── apps/
│   └── mobile/                 # Flutter Android app
├── services/
│   └── backend/                # Laravel API + Filament admin + public web pages
├── contracts/
│   └── openapi.yaml
├── infra/
│   ├── docker-compose.yml
│   ├── nginx/
│   └── scripts/
├── docs/                       # this documentation pack (START_HERE.md, AGENTS.md, legal/, ...)
└── .cursor/rules/
```

## 2. Mobile stack

Use current stable releases at implementation time and pin them in lockfiles.

Recommended components:

- Flutter and Dart
- Riverpod for state and dependency injection
- GoRouter for navigation/deep links
- Dio for HTTP
- Freezed/json_serializable for immutable DTOs
- Drift for local cache and watchlist data
- Firebase Cloud Messaging for push delivery
- native Android in-app review API through a maintained Flutter package after stabilization

Rules:

- application ID must remain `com.cryptosignals`
- target SDK 36
- minimum SDK 26 by default
- no Firebase Analytics, Crashlytics, AdMob, Facebook SDK, or advertising ID in the recovery release
- rely on Play Android vitals plus backend observability for initial crash/health monitoring
- notification permission is requested only after an explanatory screen
- installation identity is a random app-generated UUID, not IMEI, Android ID, phone number, advertising ID, or device fingerprint

Suggested mobile layers:

```text
lib/
├── app/
├── core/
│   ├── config/
│   ├── networking/
│   ├── storage/
│   ├── theme/
│   └── widgets/
├── features/
│   ├── onboarding/
│   ├── home/
│   ├── signals/
│   ├── performance/
│   ├── watchlist/
│   ├── notifications/
│   └── settings/
└── data/
    ├── api/
    ├── db/
    ├── models/
    └── repositories/
```

## 3. Backend stack

- current stable Laravel release
- PHP version supported by that Laravel release, pinned in the repository
- PostgreSQL
- Redis for queueing, caching, rate limiting, and scheduler locks
- Filament for the internal admin panel
- Laravel queue workers and scheduler
- server-rendered public signal/performance pages
- OpenAPI as the public contract

Keep one deployable backend application for V1.

## 4. Core backend modules

```text
Domain/Market
Domain/Signals
Domain/Performance
Domain/Notifications
Domain/Installations
Domain/Content
Domain/Admin
```

Each module should have explicit application services and tests for important rules. Avoid a generic service/repository maze.

## 5. Market-data architecture

The mobile app never contacts exchanges directly.

Define interfaces:

```text
MarketDataProvider
- name()
- isDevelopmentOnly()
- getTicker(instrument)
- getCandles(instrument, interval, from, to, timeoutMilliseconds) -> MarketCandleBatch
- getBatchTickers(instruments)
- health()
```

Initial provider implementation can use a reliable public exchange API selected during implementation. Provider-specific identifiers must remain isolated behind the adapter.

Requirements:

- cache public market data
- respect provider rate limits
- exponential backoff with jitter
- provider health and last-success timestamps
- no false “live” label when data is delayed
- never fill or interpolate provider candle gaps; report incomplete ranges
- reject development-only adapters in production
- ability to add a second provider later without changing the signal domain

## 6. Signal engine

The backend is authoritative.

Flow:

```text
Admin publishes signal snapshot
        ↓
Signal becomes ACTIVE_NOT_TRIGGERED
        ↓
Scheduler consumes market data
        ↓
Domain evaluator appends lifecycle events
        ↓
Projection updates current status
        ↓
Performance aggregates recalculate
        ↓
Notification job sends deduplicated event
```

Important properties:

- evaluator is idempotent
- events have deterministic idempotency keys
- published snapshots are immutable
- projections can be rebuilt from events
- manual overrides are explicit events, never database edits without history

## 7. Push architecture

Store only what is needed:

- random installation UUID
- FCM token
- platform/app version
- locale/timezone
- notification category preferences
- pair/topic subscriptions
- last seen timestamp

Do not store contact information because the recovery release has no account.

A user can choose **Delete device data** in Settings. The backend deletes the installation record, token, and preferences; the app rotates its local installation UUID if notifications are enabled again later.

## 8. Security

- production HTTPS only
- HSTS and secure headers on public web/admin surfaces
- admin authentication with MFA if supported by the chosen identity method
- least-privilege database and deployment credentials
- encrypted secrets through deployment environment/secret manager
- rate limiting on public and installation endpoints
- CSRF protection on admin/web forms
- audit log for admin publication and overrides
- sanitize public rich text; prefer restricted Markdown/plain text
- no API secrets in the mobile binary
- no admin endpoint accessible from public read tokens

## 9. Infrastructure

V1 does not need Kubernetes.

Recommended production components:

- one application server or small managed container deployment
- managed or securely backed-up PostgreSQL
- Redis
- Nginx/reverse proxy
- object storage only if images/assets require it
- scheduled database backups
- uptime/health monitor

Required environments:

- local
- staging
- production

Staging must use a separate database, FCM configuration, admin credentials, and API base URL.

## 10. Observability

Minimum useful observability:

- structured backend logs without signal secrets or installation tokens
- queue failure dashboard
- market-provider latency/error metrics
- scheduler heartbeat
- notification send/failure counts
- signal evaluation anomaly count
- public health endpoint that excludes sensitive details

Do not add invasive mobile analytics to the recovery release.
