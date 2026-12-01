#!/bin/bash
# Startup for the Invoice Manager API container on Render.
set -e

cd /var/www/html

# Wait briefly, then apply database migrations. Retry a few times because
# the database (Neon) may need a moment to accept connections on cold start.
echo "Running database migrations..."
attempt=1
until php artisan migrate --force; do
    if [ "$attempt" -ge 10 ]; then
        echo "Migrations failed after ${attempt} attempts, aborting."
        exit 1
    fi
    attempt=$((attempt + 1))
    echo "Migration attempt failed, retrying in 3s (attempt ${attempt}/10)..."
    sleep 3
done

# Public storage symlink (safe to ignore if it already exists)
php artisan storage:link || true

# Cache configuration for production performance
php artisan config:cache

# Serve with the PHP built-in server (multiple workers for concurrency)
export PHP_CLI_SERVER_WORKERS=4
exec php artisan serve --host=0.0.0.0 --port="${PORT:-8000}"
