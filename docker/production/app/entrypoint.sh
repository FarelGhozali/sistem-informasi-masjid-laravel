#!/bin/sh
set -e

cd /var/www/html

# SQLite lives in the same persistent volume as storage. Create the file before
# migrating so a fresh volume is usable without any manual setup.
if [ "${DB_CONNECTION:-sqlite}" = "sqlite" ]; then
  DB_FILE="${DB_DATABASE:-database/database.sqlite}"
  DB_DIR="$(dirname "$DB_FILE")"
  if ! mkdir -p "$DB_DIR" || ! touch "$DB_FILE"; then
    echo "entrypoint: cannot create SQLite database at $DB_FILE" >&2
    exit 1
  fi
fi

# A generated key must survive restarts: it is written into the storage volume
# and reused, otherwise every restart would invalidate sessions and encrypted
# values. An APP_KEY passed in through the environment always wins.
KEY_FILE=storage/app/.app-key
if [ -z "${APP_KEY}" ] && [ -f "$KEY_FILE" ]; then
  APP_KEY="$(cat "$KEY_FILE")"
  export APP_KEY
fi
if [ -z "${APP_KEY}" ]; then
  APP_KEY="$(php artisan key:generate --show)"
  export APP_KEY
  printf '%s\n' "$APP_KEY" > "$KEY_FILE"
  echo "entrypoint: generated APP_KEY and stored it in $KEY_FILE"
fi

echo "entrypoint: running migrations"
migrated=""
for i in $(seq 1 30); do
  if php artisan migrate --force; then
    migrated=1
    break
  fi
  echo "entrypoint: database not ready yet (attempt $i)"
  sleep 2
done
if [ -z "$migrated" ]; then
  echo "entrypoint: could not reach the database, giving up"
  exit 1
fi

# Seed once, never on every restart. The marker lives in the persistent volume,
# so down/up cycles keep the data and the demo ledger is never replaced (the
# finance seeder rewrites every transaction) or duplicated. Remove the marker
# manually inside the container to deliberately seed again.
SEED_MARKER=storage/app/.seeded
if [ "${SEED_DEMO_DATA:-true}" = "true" ] && [ ! -f "$SEED_MARKER" ]; then
  echo "entrypoint: running the demo seeder for the first time"
  php artisan db:seed --force
  printf '%s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" > "$SEED_MARKER"
  echo "entrypoint: seeder done, marker written to $SEED_MARKER"
else
  echo "entrypoint: skipping the seeder (already seeded or SEED_DEMO_DATA=false)"
fi

# public/storage is a symlink created at runtime: the storage directory itself
# lives on a volume, so the link cannot be baked into the image. --force makes
# a stale link from a previous image harmless.
echo "entrypoint: linking public storage"
php artisan storage:link --force

echo "entrypoint: caching configuration, routes and views"
php artisan optimize

# Migrations and seeding run as root above; php-fpm runs as www-data and must
# own the SQLite file (and its journal) plus the storage tree at runtime. With
# a bind mount the host may already own these files and refuse chown, so treat
# failures as a warning instead of aborting startup.
if ! chown -R www-data:www-data storage 2>/dev/null; then
  echo "entrypoint: warning: could not chown storage (bind mount owned by host)"
fi

echo "entrypoint: ready"
exec php-fpm
