# Owner Inputs Required

Cursor should not block normal development for these items. They are required before the final production submission.

## Required before final legal pages

- final legal developer/entity name exactly as it should appear publicly
- final developer/public support email
- final privacy contact email
- public website/domain for:
  - privacy policy
  - risk disclosure/terms
  - support/contact
  - public signal pages
- hosting provider name if it should be named in the privacy policy

## Required before the signed release

- access to the existing Play Console app
- confirmation of Play App Signing status
- existing upload key or approved reset path
- next available version code
- final app icon and brand assets, or approval to modernize the old identity
- production API/domain credentials

### Production FCM Android configuration

Push delivery stays disabled in development builds until owner-supplied Firebase files are added locally (never commit them):

1. Create a Firebase project for package `com.cryptosignals` with Cloud Messaging enabled.
2. Download the real `google-services.json` for the Android app and save it as `apps/mobile/android/app/google-services.json` (gitignored).
3. Generate `apps/mobile/lib/firebase_options.dart` (for example via FlutterFire CLI) or copy `firebase_options.example.dart` and replace every placeholder with the real project values (gitignored).
4. Build with `--dart-define=FIREBASE_ENABLED=true` for release candidates that should register FCM tokens.
5. Confirm the backend can reach FCM server credentials in production (Stage 5 deployment); local development uses installation registration without live push send.

Placeholder templates committed in the repo:

- `apps/mobile/android/app/google-services.json.example`
- `apps/mobile/lib/firebase_options.example.dart`

CI copies these placeholders only to compile release APKs; they do not deliver production push.

## Required before production submission

- resolution of Personal vs Organization developer account requirement
- final distribution countries
- owner approval of the Financial Features declaration
- owner approval of Data Safety answers
- owner approval of final store listing and screenshots

## Optional, not a V1 blocker

- old source code
- old backend/database
- old design assets
- historical signal records

Old signal records must not be imported into the rebuilt performance metric unless they contain trustworthy immutable publication and outcome evidence.
