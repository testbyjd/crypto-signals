# Impax24 Crypto Signals Relaunch — Cursor Documentation Pack

**Version:** 1.0  
**Prepared:** 2026-08-22  
**Primary app:** Crypto Signals  
**Existing Android package:** `com.cryptosignals`

This pack is the source of truth for rebuilding and restoring the old Impax24 Crypto Signals app. It is designed to be placed in a new repository and read by Cursor before implementation begins.

## How to use this pack

1. This pack lives in `docs/` at the repository root.
2. Open the repository root in Cursor.
3. Paste the contents of `docs/PASTE_INTO_CURSOR.md` into Cursor Agent.
4. Cursor must read, in this order:
   - `docs/START_HERE.md`
   - `docs/AGENTS.md`
   - `docs/PROJECT_MASTER_SPEC.md`
   - `docs/EXECUTION_PLAN.md`
   - the remaining technical and release documents
5. Cursor should create the application code at the repository root, beside `docs/` — it must not modify or replace these documents.

## Documentation priority

If two files conflict, use this priority:

1. `START_HERE.md`
2. `AGENTS.md`
3. `PROJECT_MASTER_SPEC.md`
4. `PLAY_RECOVERY_AND_COMPLIANCE.md`
5. `EXECUTION_PLAN.md`
6. Other documents

## Review policy

This project must not be slowed down by review theatre.

- Cursor runs automated validation at every stage and fixes failures immediately.
- There is no manual review after every milestone.
- Human input is required only for genuine owner-only blockers and the final release candidate.
- A single final Google Play compliance check is required immediately before submission because policies and Console forms can change.

## Key product decision

The old app will not be revived as a generic feed of unverifiable “buy/sell calls.” The rebuilt product is:

> **A transparent crypto market alerts and trade-setup app with timestamped signals, clear risk levels, and a complete outcome history.**

The recovery release intentionally excludes accounts, ads, payments, exchange connections, wallets, custody, and automated trading. This reduces policy risk and lets the old listing return with a stable, useful product first.
