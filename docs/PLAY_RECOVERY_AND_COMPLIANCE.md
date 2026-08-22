# Google Play Recovery and Compliance

**Policy reference check date:** 2026-08-22

This file contains only the compliance work necessary to restore the app. It is not permission to create endless policy-audit tasks.

## 1. Recovery strategy

The existing app is **Removed by Google**, not suspended. Google states that users, statistics, and ratings are retained when a compliant update is approved for a removed app.

Therefore:

- use the existing Play listing
- keep package `com.cryptosignals`
- use the existing Play App Signing relationship
- upload a higher version code
- submit a complete policy-compliant update
- do not create a new package merely to avoid the old removal
- do not appeal the valid privacy-policy removal unless new evidence shows the enforcement was factually wrong

## 2. Current removal cause

The supplied Console screen states:

> Privacy policy in Google Play User Data policy: Invalid privacy policy

The new release must have:

- a valid privacy policy in Play Console
- the same policy accessible inside the app
- an active, globally accessible, non-geofenced HTML URL
- no PDF-only policy
- clear app/developer identity
- privacy contact method
- accurate data types, purposes, sharing, security, retention, and deletion statements
- exact consistency with the implemented SDKs and Data Safety answers

A draft is included in `legal/PRIVACY_POLICY_DRAFT.md`. It contains placeholders that the owner must finalize.

## 3. Data-minimization decision

The recovery release intentionally has:

- no account creation
- no email, phone, or social login
- no ads or advertising ID
- no analytics SDK
- no exchange credentials
- no wallet addresses or keys
- no payment processing
- no contacts, location, camera, microphone, files, SMS, or phone permissions

Expected server-side installation data:

- random app-generated installation UUID
- FCM push token
- app version/platform
- locale/timezone
- notification preferences
- last-seen timestamp
- ordinary security/server logs, potentially including IP address for a limited period

The user can delete the installation record from Settings. Even though no account exists, this control reduces privacy risk and improves trust.

## 4. Android permissions

Expected manifest permissions:

- internet/network state where required
- `POST_NOTIFICATIONS` on supported Android versions
- Firebase messaging receiver/service declarations required by FCM

Any additional permission requires a documented product reason before it is added. Do not request location, contacts, storage, camera, microphone, phone, SMS, accessibility, VPN, or package-list access.

## 5. Data Safety worksheet

A draft worksheet is included in `legal/DATA_SAFETY_WORKSHEET.md`.

Immediately before submission, compare the final dependency/SDK inventory and backend behavior against the worksheet once. Do not copy declarations blindly from this document if implementation changed.

## 6. Financial Features declaration

Google requires every published app to complete the Financial Features declaration.

Because this product provides actionable crypto trade setups, the expected truthful category is:

- **Financial advice**

Potentially also select **Other** only if the final form and final functionality require it.

Do not select:

- “My app doesn’t provide any financial features” while trade signals remain in the product
- cryptocurrency exchange
- cryptocurrency wallet
- stock trading/portfolio management

unless the implemented app actually adds those capabilities. They are explicitly out of scope.

A disclaimer saying “not financial advice” does not justify a false Console declaration. The declaration describes functionality; the legal disclosure explains limits and risk.

## 7. Personal vs Organization developer account

The supplied Play Console screenshot shows a **Personal account**. Google’s current account-type guidance says developers providing financial products and services should use an Organization account, and organization verification requires organization details such as a D-U-N-S number.

This is an owner/Google Play support decision, not a Cursor coding task.

Before production submission, the owner must:

1. check Play Console account requirements and notifications
2. contact Play support if the correct path is unclear
3. convert/verify the existing account if the Console permits it, or use the official app/account transfer process to a verified organization account if required

Do not create another account or transfer the app through unofficial methods.

Development may continue before this is resolved, but production submission may not.

## 8. Target API requirement

Starting August 31, 2026, Google Play app updates must target Android 16 / API level 36 or higher.

This rebuild must target API 36 from the start. Do not plan a temporary lower-target release.

## 9. Store listing rules

- title must remain within Google Play’s current limit
- no guaranteed profit, fixed accuracy, quick money, or “100x” claims
- screenshots must represent real shipped UI
- no false exchange logos or implied partnerships
- no unsupported “verified by” language
- state that signals are informational and high risk
- developer/contact information must be current

A draft listing is included in `STORE_LISTING_DRAFT.md`.

## 10. Target audience and content

- set target audience to adults, 18+
- do not include children in targeting
- no gambling-like rewards, simulated winnings, or deposit prompts
- no UGC/community in V1
- no financial transactions inside the app

## 11. Submission path

1. Complete app and backend.
2. Deploy the privacy-policy HTML page and public API/web pages.
3. Build target API 36 AAB with the existing package/signing relationship.
4. Upload to internal testing.
5. Run Play pre-launch report and fix real failures.
6. Verify App content: privacy policy, Data Safety, Financial Features, ads, target audience, content rating, app access.
7. Resolve account type/verification.
8. Submit one complete production update.

Do not use production review as the testing environment.

## 12. Single final policy check

Google Play rules and forms change. Recheck the official links in `docs/OFFICIAL_REFERENCES.md` once immediately before submission. This is the only planned policy refresh unless Google sends a new notice.
