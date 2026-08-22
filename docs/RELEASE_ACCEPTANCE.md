# Release Acceptance Criteria

The release candidate is ready only when every critical item below passes. This is the final quality gate, not a request for repeated audits.

## Product

- Home, Signals, Signal detail, Performance, Watchlist, and Settings are complete.
- No account, ads, billing, wallet, exchange-key, or auto-trading feature exists.
- Every published signal shows entry, targets, stop, expiry, risk, rationale, and timestamp.
- Published values cannot be silently edited or deleted.
- Wins, losses, cancellations, expiry, and ambiguity remain visible.
- Performance metrics display sample size and methodology version.
- Stale market data is clearly labeled.

## Signal correctness

- Long and short entry/target/stop geometry is validated.
- Entry trigger occurs only after publication and before expiry.
- Cancellation after entry cannot be excluded from results.
- Same-candle target/stop ambiguity is handled according to the documented rule.
- Calculation jobs are idempotent.
- Rebuilding projections produces the same result.
- Manual override requires a reason and remains visible.

## Mobile quality

- application ID is `com.cryptosignals`
- target SDK is 36
- release AAB builds successfully
- fresh install works
- upgrade-style install over a compatible test build preserves local settings/cache where expected
- offline cached experience works
- deep links and notifications open the correct screen
- denied/revoked notification permission does not break the app
- no critical clipping at common text scales
- no unrelated Android permissions

## Backend quality

- clean migrations and seeders work
- admin login is secure
- public APIs are rate-limited and versioned
- market provider failures do not create false signal events
- queue retry does not duplicate notifications/events
- installation deletion is idempotent
- backups and restore steps are documented and tested once on staging

## Privacy and Play

- privacy policy is live on a public HTML URL
- the same URL is accessible in-app and entered in Play Console
- privacy policy identifies the final app/developer and contact method
- SDK/data inventory matches Data Safety answers
- Financial Features declaration is truthful
- target audience is adults/18+
- ads declaration says no ads
- store text contains no profit guarantee or misleading accuracy claim
- Personal/Organization account requirement is resolved
- signing/upload key and next version code are confirmed

## Final artifacts

- production AAB
- mapping/symbol files where applicable
- final screenshots and feature graphic
- final store listing copy
- final privacy policy and risk disclosure
- deployment version/tag
- short rollback plan

Only after these pass should the owner approve production submission.
