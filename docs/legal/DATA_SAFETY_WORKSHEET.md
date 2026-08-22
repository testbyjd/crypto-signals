# Google Play Data Safety Worksheet — Recovery Release

Verified against implementation on **2026-08-22** (Stage 5). Re-check once immediately before Play submission if dependencies or logging change.

## App-level questions

- Account creation: **No**
- Ads: **No**
- In-app purchases: **No**
- Data encrypted in transit: **Yes, HTTPS/TLS required in production**
- Users can request deletion: **Yes — Settings → Delete device data** (also inactivity prune)
- Data sold: **No**
- Data shared for advertising: **No**

## Collected / processed data (actual)

### Device or other identifiers

Collected:

- random App installation UUID
- installation bearer secret (device secure storage; server stores hash only)
- Firebase Cloud Messaging registration token (only when push is enabled and Firebase is configured)

Purpose:

- App functionality
- notification delivery
- security / abuse prevention

Handling:

- not used for advertising
- not linked to name / email / account (no account exists)
- deletable through the App and via inactivity prune

### App information and performance

Collected by the App → API:

- App version string
- platform (`android`)

Not collected:

- Firebase Analytics events
- Crashlytics reports
- advertising ID
- other mobile analytics SDKs

Server logs may include ordinary HTTP diagnostics (endpoint, status, timing, error class). Confirm Play form wording for “App info and performance” at submission time; if declaring, purpose is App functionality / security, not advertising.

### Approximate location

- **Not intentionally collected by the App.**
- Server security / access logs may receive an IP address as part of ordinary HTTPS operation. If Google’s current Data Safety definitions treat ephemeral IP logging as Approximate location, declare it for App functionality / security only, not shared for advertising, and note retention of `[LOG_RETENTION_DAYS, DEFAULT 30]` days.

### App activity

- No behavior-analytics SDK.
- Functional settings only: notification categories, quiet hours, subscribed pair topics.
- Local watchlist and offline cache stay on device.

### Personal information

- No name, email, phone, address, account ID, or social profile collected by the App.
- Support / privacy email may contain information voluntarily provided outside the App flow.

### Financial information

- No payment, purchase, wallet, exchange account, or transaction data collected.

### Device locale / timezone

- Locale and timezone strings may be sent with installation registration / updates for preference handling (quiet hours context). Treat as App functionality, not advertising profiling.

### Sensitive permissions / data

Not collected:

- contacts
- precise or background location
- photos / files
- camera
- microphone
- SMS / call data
- health data
- calendar
- installed-app inventory
- advertising ID

## Third-party SDK inventory (actual)

Present in the recovery release mobile app:

- Firebase Core + Firebase Cloud Messaging (push only; optional at runtime via `FIREBASE_ENABLED`)
- standard Flutter / AndroidX / Google Play services libraries pulled by FCM

Explicitly absent:

- AdMob or other advertising SDKs
- Firebase Analytics
- Firebase Crashlytics
- Facebook / Meta SDK
- attribution / fingerprinting SDKs
- exchange-account or wallet SDKs
- in-app billing / Play Billing client
- unused `connectivity_plus` and `cupertino_icons` (removed in Stage 5)

## Android permissions (merged release intent)

Expected app-declared:

- `INTERNET`
- `POST_NOTIFICATIONS`
- explicit `AD_ID` removal marker

Also merged from Firebase / Google Play services for FCM (required for push):

- `WAKE_LOCK`
- `ACCESS_NETWORK_STATE` (Play services IID / messaging; not from an unused connectivity plugin)
- `com.google.android.c2dm.permission.RECEIVE`

Not expected:

- advertising ID collection enabled
- location, contacts, camera, microphone, SMS, phone, storage

## Final verification command

Before submission, run:

```bash
./infra/scripts/stage5_dependency_and_secret_scan.sh
```

Compare the report with:

1. this worksheet
2. the live privacy policy HTML
3. Play Console Data Safety answers
4. the release AAB merged manifest permissions
