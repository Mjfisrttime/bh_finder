#!/usr/bin/env bash
set -euo pipefail

export PORT="${PORT:-10000}"

# Bind Apache to Render's dynamic $PORT
sed -ri "s/^Listen .*/Listen ${PORT}/" /etc/apache2/ports.conf
echo "ServerName localhost" > /etc/apache2/conf-available/servername.conf
a2enconf servername >/dev/null 2>&1 || true

# Support cloud MySQL custom CA certificates (e.g. Aiven ca.pem) via env var
if [ -n "${MYSQL_ATTR_SSL_CA_CONTENT:-}" ]; then
    CA_PATH="/tmp/mysql-ca.pem"
    if printf '%s' "${MYSQL_ATTR_SSL_CA_CONTENT}" | grep -q "BEGIN CERTIFICATE"; then
        printf '%b\n' "${MYSQL_ATTR_SSL_CA_CONTENT}" > "${CA_PATH}"
    else
        printf '%s' "${MYSQL_ATTR_SSL_CA_CONTENT}" | base64 -d > "${CA_PATH}"
    fi
    chmod 644 "${CA_PATH}"
    export MYSQL_ATTR_SSL_CA="${CA_PATH}"
fi

# Ensure writable storage directories & public storage link
mkdir -p storage/framework/cache/data \
         storage/framework/sessions \
         storage/framework/views \
         storage/logs \
         storage/app/public/rooms \
         bootstrap/cache

# Hydrate seeded room photos onto ephemeral container disk if missing
if [ -d "database/seeders/data/rooms" ]; then
    cp -n database/seeders/data/rooms/* storage/app/public/rooms/ 2>/dev/null || true
fi

php artisan storage:link --force >/dev/null 2>&1 || true
chown -R www-data:www-data storage bootstrap/cache

# Clear stale caches, then warm config/route caches
php artisan config:clear
php artisan route:clear

if [ "${RUN_MIGRATIONS:-false}" = "true" ]; then
    echo "[entrypoint] Running database migrations..."
    php artisan migrate --force
fi

if [ "${RUN_LEGACY_SEED:-false}" = "true" ]; then
    echo "[entrypoint] Seeding initial dataset & training AI models..."
    php artisan db:seed --force
    php artisan ai:train || echo "[entrypoint] Warning: ai:train exited non-zero; continuing startup."
fi

php artisan config:cache
php artisan route:cache

echo "[entrypoint] Starting Apache on port ${PORT}..."
exec apache2-foreground
