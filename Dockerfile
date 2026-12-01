# Production image for the Laravel 12 Invoice Manager API (Render free tier, 512 MB RAM)
FROM php:8.3-cli

# System libraries needed to build the PHP extensions below
RUN apt-get update && apt-get install -y --no-install-recommends \
        libpq-dev \
        libonig-dev \
        libxml2-dev \
        libcurl4-openssl-dev \
        libzip-dev \
        unzip \
    && docker-php-ext-install \
        pdo_pgsql \
        pgsql \
        mbstring \
        dom \
        simplexml \
        xml \
        curl \
        zip \
        bcmath \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

# Composer 2 from the official Composer image
COPY --from=composer:2 /usr/bin/composer /usr/bin/composer

WORKDIR /var/www/html

# Install PHP dependencies first (better Docker layer caching).
# --no-scripts: artisan does not exist yet at this stage, so Laravel's
# post-autoload-dump / package:discover cannot run here; discovery is run
# explicitly after the application code is copied (see below).
COPY composer.json composer.lock ./
RUN composer install --no-dev --optimize-autoloader --no-interaction --no-scripts

# Copy the application code (vendor/, .env, tests/ etc. are excluded via .dockerignore)
COPY . .

# Now that the full app is present, run package discovery for Sanctum etc.
RUN composer dump-autoload --optimize \
    && php artisan package:discover --ansi

# Entrypoint: migrate, link storage, cache config, then serve
COPY docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh
RUN chmod +x /usr/local/bin/docker-entrypoint.sh

EXPOSE 8000

ENTRYPOINT ["docker-entrypoint.sh"]
