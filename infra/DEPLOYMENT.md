# Production deployment (Stage 5)

This is the recovery-release production layout. Owner secrets stay outside git.

## Components

- PostgreSQL 17
- Redis 7
- Laravel API container (`services/backend/Dockerfile`)
- `schedule:work` and `queue:work` sidecars
- Nginx TLS reverse proxy (`infra/nginx/crypto-signals.conf`)

## Files the owner must supply (never commit)

| File | Purpose |
| --- | --- |
| `infra/.env.production` | Compose DB/Redis/TLS ports |
| `services/backend/.env.production` | Laravel production env (from `.env.production.example`) |
| TLS certs in `TLS_CERTS_DIR` | `fullchain.pem` + `privkey.pem` |
| Firebase / FCM server credentials | Push send path |
| Upload keystore + `apps/mobile/android/key.properties` | Play AAB signing |

## Bring-up checklist

1. Copy templates:
   - `cp services/backend/.env.production.example services/backend/.env.production`
   - `cp infra/.env.example infra/.env.production` and strengthen passwords
2. Set `APP_KEY` (`php artisan key:generate --show`) and absolute `LEGAL_*` HTTPS URLs.
3. Replace `server_name` in `infra/nginx/crypto-signals.conf`.
4. Build and start:

```bash
docker compose -f infra/docker-compose.yml -f infra/docker-compose.prod.yml --env-file infra/.env.production up -d --build
```

5. Run migrations:

```bash
docker compose -f infra/docker-compose.yml -f infra/docker-compose.prod.yml --env-file infra/.env.production exec api php artisan migrate --force
```

6. Health checks:

```bash
curl -fsS https://api.example.com/v1/health
curl -fsS https://api.example.com/up
```

7. Confirm legal pages resolve on the public domain used by Play Console.

## Mobile release build (unsigned smoke vs signed RC)

```bash
cd apps/mobile
flutter build appbundle --release \
  --dart-define=API_BASE_URL=https://api.example.com/v1 \
  --dart-define=FIREBASE_ENABLED=true
```

Signed Play uploads require owner `key.properties` + upload keystore. Without them the Gradle release config falls back to the debug keystore for local smoke only.

## Staging

Use a separate database, Redis, FCM project, admin credentials, and `APP_URL`. Do not point staging at production secrets.
