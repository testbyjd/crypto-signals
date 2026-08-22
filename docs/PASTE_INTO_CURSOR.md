# Paste This Into Cursor Agent

Read `START_HERE.md`, `AGENTS.md`, `PROJECT_MASTER_SPEC.md`, `EXECUTION_PLAN.md`, `TECHNICAL_ARCHITECTURE.md`, `API_AND_DATA_MODEL.md`, `UI_UX_SPEC.md`, and `PLAY_RECOVERY_AND_COMPLIANCE.md` before writing code.

Then build the Impax24 Crypto Signals recovery release according to those documents.

Operating rules:

1. Preserve Android package `com.cryptosignals`.
2. Work autonomously through the stages in `EXECUTION_PLAN.md`.
3. Do not ask for milestone-by-milestone approval.
4. Run automated checks, fix failures, update `PROGRESS.md`, and continue.
5. Ask me only for a real blocker listed in `OWNER_INPUTS_REQUIRED.md`.
6. Do not add accounts, ads, payments, wallets, exchange connections, auto trading, UGC, or iOS to V1.
7. Build the complete Flutter UI with realistic fixtures before waiting for backend integration.
8. Keep published signals append-only and implement the documented deterministic performance methodology.
9. Do not submit anything to Google Play. Prepare the release candidate and final Console checklist; I will handle/approve owner-only Play actions.

Start with Stage 0 now. Report only: current stage, completed work, tests run, next action, and any real blocker.
