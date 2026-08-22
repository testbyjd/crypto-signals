# Backup and restore procedure

Authoritative product data lives in PostgreSQL. Redis is disposable cache/queue state for V1.

## What to back up

- PostgreSQL database (`crypto_signals` by default)
- Laravel `storage/` if admin-uploaded assets exist (optional in V1)
- Environment / secret manager values (outside git)

Do not back up Redis as the source of truth.

## Automated backup script

```bash
./infra/scripts/backup-postgres.sh
```

Defaults:

- reads `infra/.env.production` or `infra/.env.example`
- writes timestamped `pg_dump` custom-format files under `infra/backups/`
- keeps the newest 14 dumps unless `BACKUP_KEEP` is set

Schedule on the host with cron, for example daily at 02:15 UTC:

```cron
15 2 * * * /path/to/repo/infra/scripts/backup-postgres.sh >> /var/log/crypto-signals-backup.log 2>&1
```

## Restore

1. Put the API into maintenance / stop writers if possible.
2. Restore:

```bash
./infra/scripts/restore-postgres.sh infra/backups/crypto_signals_YYYYMMDD_HHMMSS.dump
```

3. Run `php artisan migrate --force` only if restoring an older dump onto a newer schema intentionally.
4. Smoke-check `/v1/health`, `/v1/bootstrap`, one public signal page, and admin login.
5. Confirm append-only signal history and performance snapshot rows look intact.

## Verification after restore

- `GET /v1/health` returns ok
- published signals still list with original prices
- installation prune command dry-run succeeds: `php artisan installations:prune-inactive --dry-run`
- no secrets from `.env.production` were copied into the dump directory naming

## Offsite copies

Copy `infra/backups/*.dump` to object storage or another region. Encrypt at rest using the host/provider tools. Retention for dumps should be at least 14 days for the recovery release.
