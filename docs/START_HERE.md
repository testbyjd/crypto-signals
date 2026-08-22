# Start Here

## 1. Known Google Play facts

These facts came from the current Play Console screenshots supplied by the owner:

- App name: **Crypto Signals**
- Package name: **`com.cryptosignals`**
- Developer name shown: **Impax24 inc.**
- Developer account type shown: **Personal account**
- App status: **Removed by Google**
- Removal reason: **Invalid privacy policy** under the User Data policy
- Enforcement date shown: **December 20, 2023**
- Last update attempt shown: **March 14, 2024**
- Update status shown: **Update rejected**
- Installed audience shown: approximately **1.06K**
- Google Play rating shown: approximately **2.988**

The app is removed, not suspended. The objective is to submit a policy-compliant update to the same listing and package so the old users, statistics, and rating are retained.

## 2. Product to build

Working public name:

> **Crypto Signals - Impax24**

Core promise:

> **Transparent crypto trade setups and market alerts without hidden losses, fake accuracy claims, or trade execution.**

The app should answer four questions quickly:

1. What setup is active?
2. Where are the entry, targets, stop, expiry, and risk?
3. Why was the setup published?
4. What happened to every previously published setup?

## 3. Recovery-release scope

The first production update must include:

- Home dashboard with market pulse and active setups
- Signal feed and filters
- Signal detail with entry zone, targets, stop loss, timeframe, expiry, rationale, and risk label
- Append-only signal lifecycle and visible update history
- Transparent performance dashboard
- Local watchlist
- Push notifications using explicit user permission
- Settings, privacy policy, risk disclosure, and delete-device-data control
- Internal admin panel for publishing and managing signals
- Backend market-data adapter and deterministic performance engine
- Stable Android release targeting API level 36

## 4. Explicitly excluded from the recovery release

Do not add these during V1:

- User accounts or social login
- Ads or advertising ID
- Paid subscriptions or in-app purchases
- Crypto wallet or exchange account connection
- Custody, deposits, withdrawals, swaps, or trade execution
- Automated trading bots or copy trading
- Referral schemes
- User-generated signals, chat, comments, or communities
- “AI predicts the next pump” features
- Guaranteed profit, fixed win-rate, or quick-money claims
- iOS release

These can be reconsidered only after the Android listing is restored and stable.

## 5. Non-negotiable implementation rules

- Keep the Android application ID exactly `com.cryptosignals`.
- Build a fresh codebase; old code is reference material only unless a component is demonstrably safe and current.
- Do not publish experimental builds to production.
- Do not silently edit or delete published signal prices.
- Do not hide losing or expired signals.
- Do not request permissions unrelated to core functionality.
- Do not add third-party SDKs without recording their data behavior.
- Do not call the product an exchange, wallet, broker, or investment adviser.
- Do not claim that risk disclosure removes the need for truthful Play declarations.

## 6. Required human checkpoints

Only two human checkpoints are planned:

### Checkpoint A — owner-only blockers

Development can proceed while these are unresolved, but production submission cannot:

- Google Play signing/upload-key access
- next valid version code
- final legal developer/entity name
- privacy contact email and public privacy-policy domain
- resolution of Personal vs Organization Play account requirement

### Checkpoint B — final release candidate

The owner reviews the complete release candidate once, including:

- final app build
- final screenshots/store copy
- privacy policy and risk disclosure
- Play Console declarations

No routine stage-by-stage owner approval is required.

## 7. Cursor’s first actions

1. Read every root documentation file.
2. Create the monorepo described in `TECHNICAL_ARCHITECTURE.md`.
3. Create `PROGRESS.md` from the supplied template and maintain it.
4. Bootstrap the mobile app and backend locally with Docker.
5. Implement the complete mobile UI using fixtures before waiting for the backend.
6. Continue through the execution plan autonomously.
7. Stop only for a true blocker listed in `OWNER_INPUTS_REQUIRED.md`.
