# Project Master Specification

## 1. Product identity

- **Working name:** Crypto Signals - Impax24
- **Existing Android package:** `com.cryptosignals`
- **Platform for recovery release:** Android only
- **Primary language:** English
- **Category:** Finance
- **Target audience:** Adults, 18+
- **Business model for recovery release:** Free, no ads, no purchase flow

## 2. Product thesis

A generic signal feed is easy to copy and difficult to trust. The product must differentiate through transparent records, consistent methodology, useful alerts, and a clean mobile experience.

The core value is not “we always win.” The core value is:

- a setup is timestamped before the outcome
- price-critical values cannot disappear later
- the result is calculated consistently
- wins, losses, cancellations, and non-triggered setups remain visible
- the user can understand risk before acting

## 3. User profiles

### 3.1 Active crypto trader

Wants fast alerts, structured entries and exits, and a reliable history. Often follows multiple Telegram channels and dislikes deleted losing calls.

### 3.2 Learning trader

Needs clear explanations and risk labels. Must not be pushed toward leverage or unrealistic profit expectations.

### 3.3 Returning legacy user

Already installed an older version. Needs a stable upgrade, a clear explanation of the rebuilt app, and no forced account creation.

## 4. Main navigation

Use four primary destinations:

1. **Home**
2. **Signals**
3. **Performance**
4. **Watchlist**

Settings remains fully available from the top-right app-bar action on every primary destination.

## 5. Functional scope

### 5.1 Home

The Home screen contains:

- market-state summary: bullish, neutral, volatile, or risk-off
- BTC and ETH snapshot
- active signals ordered by urgency and publication time
- recent signal outcomes
- optional daily market brief
- watchlist movements
- service-status message when data is delayed

Market-state text must be based on configured rules or an admin-authored brief. It must not pretend to be a guaranteed prediction.

### 5.2 Signal feed

Filters:

- Active / Closed / All
- Spot / Futures
- Long / Short
- Risk: Low / Medium / High
- Pair search

Active / Closed / All remain visible. Pair search expands from a search action, and the other filters are configured through one Filters bottom sheet.

Sort defaults:

- Active: newest first, then urgency
- Closed: most recently closed first

Every card shows:

- pair and source exchange
- long or short
- current status
- entry zone
- nearest target
- stop loss
- publication time

Market type, risk, timeframe, progress, and full chart detail remain available on Signal Detail without making feed cards dense.

### 5.3 Signal detail

Required fields:

- immutable public signal ID
- pair and exchange
- market type
- direction
- publication timestamp
- entry zone
- one or more take-profit targets
- stop loss
- expiry
- timeframe
- risk label
- plain-language rationale
- status timeline
- visible corrections/revisions
- outcome and normalized return when closed
- share action
- risk disclosure link

The detail screen must clearly distinguish:

- published values
- current market price
- later status events
- any explicit correction

### 5.4 Signal lifecycle

Supported statuses:

```text
DRAFT
SCHEDULED
ACTIVE_NOT_TRIGGERED
ENTRY_TRIGGERED
TARGET_PARTIAL
WON
LOST
CANCELLED_BEFORE_ENTRY
EXPIRED_NOT_TRIGGERED
AMBIGUOUS
```

Rules:

- A draft is private.
- Publication creates an immutable public timestamp and snapshot.
- Entry is triggered only after publication and before expiry.
- Cancellation is excluded from win/loss only when performed before entry and must remain visible.
- A signal cannot be deleted after publication.
- If a price-critical correction is required, publish a revision with old value, new value, time, and reason.
- Manual outcome overrides require an admin reason and remain in the history.

### 5.5 Deterministic performance methodology

The performance engine is a critical trust feature.

Base rules:

- Headline performance is calculated without leverage.
- `WIN` means TP1 was reached after entry and before stop loss.
- `LOSS` means stop loss was reached after entry and before TP1.
- Additional targets have separate hit rates.
- `CANCELLED_BEFORE_ENTRY` and `EXPIRED_NOT_TRIGGERED` are reported separately and not hidden.
- If TP and SL occur inside the same candle and tick order is unavailable, classify as `AMBIGUOUS`. For any headline conservative metric, count the ambiguous event as a loss, while also showing the separate ambiguous count.
- Fees, spread, slippage, and funding are not included unless explicitly modeled. The UI must say this.
- No performance metric may be shown without its sample size and date range.

Performance views:

- 7 days
- 30 days
- 90 days
- all time for the rebuilt methodology

Metrics:

- published signals
- triggered signals
- wins
- losses
- ambiguous outcomes
- cancelled before entry
- expired without entry
- TP1 / TP2 / TP3 hit rates
- average normalized return
- median normalized return
- maximum losing streak
- sample size

Do not mix unverifiable old-app historical calls into the rebuilt methodology. The rebuilt performance clock starts when the new immutable engine goes live.

### 5.6 Watchlist

Recovery release behavior:

- watchlist is stored locally on the device
- no account is needed
- users can add/remove supported pairs
- the app caches latest prices and 24-hour change
- notification preferences can subscribe the installation to selected pair topics

Cloud synchronization is out of scope.

### 5.7 Push notifications

Notification categories:

- new signal
- entry triggered
- target hit
- stop hit
- signal corrected or cancelled
- selected-pair price alert
- daily brief

Requirements:

- explain the value before requesting Android notification permission
- allow category-level toggles
- allow quiet hours
- never send guaranteed-profit or urgency-manipulation copy
- deep-link to the exact signal or market page
- deduplicate server-side

### 5.8 Admin panel

The internal admin panel supports:

- secure admin login
- editor and owner roles only
- create and preview signal
- schedule or publish signal
- append correction or status note
- manage daily brief
- view market-data health
- view signal calculation events
- retry failed notifications
- manage supported pairs and exchanges
- manage app configuration and legal-document URLs

There is no dual-approval workflow in V1. A clear publish confirmation and append-only audit trail are sufficient.

### 5.9 Public share pages

The backend should support a simple public web page for each signal and the overall performance page so users can share trustworthy records outside the app.

A public signal page must show the publication time, original values, timeline, and outcome. It must not expose admin data or installation identifiers.

## 6. Onboarding

Use a maximum of three screens:

1. Transparent signals and complete history
2. Risk and informational-use disclosure
3. Notification value explanation, followed by the system permission prompt only after a user action

No login wall.

## 7. Error and empty states

Required states:

- first launch with no cache
- offline with cached data
- backend unavailable
- market data delayed
- no active signals
- no watchlist items
- notification permission denied
- unsupported deep link
- app update required

The app must never show stale market data as live. Every market value has a visible last-updated time when delay matters.

## 8. Non-functional requirements

- target Android API level 36
- minimum Android API level 26 unless implementation evidence requires a change
- responsive on common phone sizes; tablets should remain usable but are not a custom V1 layout target
- cached content available during temporary network failure
- no crash on malformed or missing API fields
- all network calls timeout and retry safely
- no sensitive values in logs
- HTTPS only in production
- backend authoritative for signal lifecycle and performance
- mobile app never calculates the official outcome independently
- accessibility labels for interactive elements
- direction/status cannot rely on color alone

## 9. Growth features after restoration

Only after the recovery release is approved and stable:

- premium subscription through Google Play Billing
- advanced custom alerts
- synchronized watchlists/accounts
- Telegram and X publishing automation
- localized store listings
- iOS app
- additional market-data providers

These are not permission to expand V1 scope.
