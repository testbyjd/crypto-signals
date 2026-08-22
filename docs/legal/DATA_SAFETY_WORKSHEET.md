# Google Play Data Safety Worksheet — Recovery Release

This worksheet reflects the planned minimal-data architecture. Verify it once against the final code, SDK inventory, backend logs, and privacy policy immediately before submission.

## App-level questions

- Account creation: **No**
- Ads: **No**
- In-app purchases: **No**
- Data encrypted in transit: **Yes, HTTPS/TLS required**
- Users can request deletion: **Yes, delete-device-data control**
- Data sold: **No**
- Data shared for advertising: **No**

## Planned collected/processed data

### Device or other identifiers

Potential data:

- random App installation UUID
- Firebase Cloud Messaging registration token

Purpose:

- App functionality
- notification delivery
- security/abuse prevention

Handling:

- not used for advertising
- not linked to name/email/account because no account exists
- deletable through the App

### App information and performance

Potential data:

- App version
- OS/platform version
- API error/service diagnostic metadata

Purpose:

- App functionality
- reliability and security

Confirm whether final implementation sends this to the backend. The recovery plan intentionally excludes mobile analytics and Crashlytics SDKs.

### Approximate location

- **Not intentionally collected.**
- Server security logs may receive an IP address as part of ordinary network operation. Confirm how Google’s current Data Safety definitions and final logging configuration require this to be declared.

### App activity

- No behavior analytics planned.
- Notification preferences and pair subscriptions are functional settings, not advertising profiles.
- Confirm the current Data Safety form treatment at submission time.

### Personal information

- No name, email, phone number, address, account ID, or social profile collected by the recovery release.
- Support email may contain information voluntarily provided by the user and is handled outside the core App flow.

### Financial information

- No payment, purchase, wallet, exchange account, or transaction data collected.

### Sensitive permissions/data

Not collected:

- contacts
- precise or background location
- photos/files
- camera
- microphone
- SMS/call data
- health data
- calendar
- installed-app inventory

## Third-party SDK inventory target

Allowed for recovery release:

- Firebase Cloud Messaging only as required for push
- standard Google Play/Android libraries

Not allowed without an explicit scope and privacy update:

- AdMob or advertising SDKs
- Firebase Analytics
- Firebase Crashlytics
- Facebook/Meta SDK
- attribution SDKs
- fingerprinting/device-intelligence SDKs
- exchange-account SDKs

## Final verification command

Before submission, produce a short dependency/permission report and compare it with:

1. this worksheet
2. the live privacy policy
3. Play Console Data Safety answers
4. Android manifest permissions

Resolve mismatches before uploading the production update.
