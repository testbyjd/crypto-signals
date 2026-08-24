# AGENTS.md

This file defines how Cursor and any coding agent must operate in this repository.

## Source of truth

Read `START_HERE.md` first. The product and release scope are locked by `PROJECT_MASTER_SPEC.md` and `PLAY_RECOVERY_AND_COMPLIANCE.md`.

## Execution behavior

- Work autonomously from Stage 0 through the release candidate.
- Do not ask the owner to approve each stage.
- When a non-blocking detail is unspecified, choose the simplest secure option consistent with the docs and record it in `PROGRESS.md`.
- Ask a question only when missing information makes correct implementation impossible, such as signing access, legal identity, or a required secret.
- Run tests and static checks after each meaningful change; fix failures before moving forward.
- Do not create separate “review,” “audit,” “analysis,” or “approval” stages unless a real security, privacy, financial-calculation, or release blocker is discovered.
- Do not spend time generating duplicate planning documents. Update the existing docs only when a decision changes.

## Coding rules

- Code, identifiers, commits, tests, and technical documentation must be in English.
- Prefer clear, boring, maintainable code over clever abstractions.
- Use strict typing and explicit domain types for signal status, market type, direction, and outcome.
- Keep mobile, backend, and infrastructure boundaries clean.
- Do not let the mobile app call third-party market APIs directly.
- Do not hard-code secrets, private endpoints, API keys, package signing values, or legal contact details.
- Store all timestamps in UTC; render in the user’s local timezone.
- Use decimal-safe handling for prices and percentages. Never rely on binary floating-point for authoritative backend calculations.
- Published signal events are append-only. Corrections must create a visible revision/event with a reason.
- All public APIs must be versioned under `/v1`.
- Generate and maintain an OpenAPI contract.

## Permanent UI density rule

**SIMPLE BY DEFAULT. ADVANCED ON DEMAND.** Do not implement this as a mode or setting; it is the standard information architecture.

- Home starts with the newest active signal before market analysis, secondary content, or legal copy.
- Signals keeps lifecycle tabs visible, expands search on request, and uses one Filters action for market/direction/risk.
- Signal Detail keeps its complete data set but separates Overview, Chart, and History & transparency.
- Performance defaults to the selected range, completed sample, wins/losses, TP1 rate, average normalized return, and one chart; all other breakdowns are on demand.
- Watchlist uses compact rows that show at least four assets on a normal phone.
- Bottom navigation is Home, Signals, Performance, and Watchlist. Settings is an app-bar action.
- Primary screens use the compact `Informational only · Not financial advice` notice. Full copy remains in onboarding, Settings, public legal pages, and the one-tap notice sheet. Placement is subject to legal review.
- Preserve the gain/loss and target/stop semantic colors, explicit text/icons, 1.6× text-scale clamp, screen-reader order, and 360×800 first-viewport assertions.
- Do not reintroduce large pre-signal Market Pulse blocks, oversized ticker/watchlist cards, permanently expanded search, parallel filter controls, repeated full disclaimer cards, redundant card buttons, or a single long Signal Detail/Performance dashboard.

## Scope protection

Do not add any of the following to the recovery release:

- login/account system
- subscriptions
- ads
- exchange API keys
- wallet functionality
- auto trading
- copy trading
- UGC/community/chat
- referral rewards
- AI prediction claims
- iOS
- microservices, Kubernetes, event buses, or other infrastructure that is unnecessary for V1

## Quality policy

Use targeted validation, not ceremonial review.

Required automated checks:

- Flutter analyze and tests
- backend formatter/static analysis/tests
- API contract checks
- signal lifecycle and performance-calculation tests
- migration tests on a clean database
- release build smoke test
- dependency and secret scan before the release candidate

Do not chase an arbitrary coverage percentage. Cover the risky logic thoroughly and keep simple UI wiring tests proportionate.

## Git policy

- Use small, coherent commits.
- Never commit secrets, signing files, `.env` values, production credentials, or private keys.
- Commit generated lockfiles.
- Do not rewrite shared history.
- Each completed stage should end with one clean stage-summary commit after its tests pass.

## Communication with the owner

Status updates should be short and factual:

- current stage
- what was completed
- what is being done next
- any real blocker

Do not send long generic progress reports or ask for approval when none is needed.
