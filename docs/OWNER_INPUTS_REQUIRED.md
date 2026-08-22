# Owner Inputs Required

Cursor should not block normal development for these items. They are required before the final production submission.

## Required before final legal pages go live

- final legal developer/entity name exactly as it should appear publicly → set `LEGAL_ENTITY_NAME`
- final developer/public support email → set `LEGAL_SUPPORT_EMAIL`
- final privacy contact email → set `LEGAL_PRIVACY_EMAIL`
- public website/domain for:
  - privacy policy → `LEGAL_PRIVACY_POLICY_URL` (absolute HTTPS HTML URL, not PDF-only)
  - risk disclosure/terms → `LEGAL_RISK_DISCLOSURE_URL`
  - support/contact → `LEGAL_SUPPORT_URL`
  - public signal pages (usually the same `APP_URL` host)
- hosting provider name if named in the privacy policy → `LEGAL_HOSTING_PROVIDER`
- final publish/effective date → `LEGAL_PUBLISH_DATE`

Until these are set, the API serves placeholder-marked HTML under `APP_URL/legal/*` and returns those URLs from `/v1/content/legal`.

## Required before the signed release

- access to the existing Play Console app (`com.cryptosignals`)
- confirmation of Play App Signing status
- existing upload key or approved reset path
- next available version code (bump `apps/mobile/pubspec.yaml` version build number)
- final app icon and brand assets, or approval to ship the Stage 5 branded placeholders in `apps/mobile/store_assets/`
- production API/domain credentials (`services/backend/.env.production` from `.env.production.example`)
- upload keystore path + passwords in `apps/mobile/android/key.properties` (from `key.properties.example`; never commit)

### Production FCM Android configuration

Push delivery stays disabled in development builds until owner-supplied Firebase files are added locally (never commit them):

1. Create a Firebase project for package `com.cryptosignals` with Cloud Messaging enabled.
2. Download the real `google-services.json` for the Android app and save it as `apps/mobile/android/app/google-services.json` (gitignored).
3. Generate `apps/mobile/lib/firebase_options.dart` (for example via FlutterFire CLI) or copy `firebase_options.example.dart` and replace every placeholder with the real project values (gitignored).
4. Build with `--dart-define=FIREBASE_ENABLED=true` for release candidates that should register FCM tokens.
5. Confirm the backend can reach FCM server credentials in production (see `infra/DEPLOYMENT.md`); local development uses installation registration without live push send.

Placeholder templates committed in the repo:

- `apps/mobile/android/app/google-services.json.example`
- `apps/mobile/lib/firebase_options.example.dart`

CI copies these placeholders only to compile release APKs/AABs; they do not deliver production push.

## Required before production submission

- resolution of Personal vs Organization developer account requirement
- final distribution countries
- owner approval of the Financial Features declaration
- owner approval of Data Safety answers (aligned with `docs/legal/DATA_SAFETY_WORKSHEET.md`)
- owner approval of final store listing and screenshots
- live privacy policy URL matching the implemented data practices

## Optional, not a V1 blocker

- old source code
- old backend/database
- old design assets
- historical signal records

Old signal records must not be imported into the rebuilt performance metric unless they contain trustworthy immutable publication and outcome evidence.

## Release-readiness guard

The public legal pages still render owner placeholders (`[LEGAL ENTITY]`,
`[PRIVACY EMAIL]`, `[SUPPORT EMAIL]`, `[PUBLIC WEBSITE]`, `[PUBLISH DATE]`).
Submitting with these in place would reproduce the exact "invalid privacy
policy" removal, so this is enforced rather than trusted to a checklist:

1. Replace every placeholder in `docs/legal/` and the published pages.
2. Set `LEGAL_RELEASE_READY=true` in the production environment.
3. `LegalPagesReleaseReadinessTest` then asserts no placeholder survives on
   `/legal/privacy`, `/legal/risk` and `/legal/support`. Until the flag is set
   those assertions skip, so they cannot pass silently while unfilled.
