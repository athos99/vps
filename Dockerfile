# syntax=docker/dockerfile:1
# Les quatre images partagent le même socle, évitant les doublons sur le disque.
FROM php:8.5-apache AS phpbase
RUN apt-get update \
    && apt-get install -y --no-install-recommends libicu-dev libpq-dev libzip-dev libonig-dev util-linux \
    && docker-php-ext-install -j2 intl pdo_pgsql zip \
    && (php -r 'exit(extension_loaded("mbstring") ? 0 : 1);' || docker-php-ext-install -j2 mbstring) \
    && a2enmod rewrite \
    && cp "$PHP_INI_DIR/php.ini-production" "$PHP_INI_DIR/php.ini" \
    && rm -rf /var/lib/apt/lists/*
WORKDIR /var/www/html

FROM phpbase AS demo
ARG APP
RUN case "$APP" in app1|app2|app3) ;; *) exit 1;; esac
COPY sites/${APP}/public/ ./public/
COPY infra/apache/demo.conf /etc/apache2/sites-available/000-default.conf
COPY infra/apache/demo.ini /usr/local/etc/php/conf.d/zz-vps.ini
EXPOSE 80

# uxsrc est le contexte BuildKit préparé par scripts/build-images.sh.
FROM phpbase AS vendor
COPY --from=composer:2 /usr/bin/composer /usr/local/bin/composer
ENV COMPOSER_ALLOW_SUPERUSER=1
COPY --from=uxsrc / /var/www/html/
RUN composer install --no-dev --no-scripts --no-progress --no-interaction --prefer-dist --optimize-autoloader \
    && composer dump-autoload --no-dev --optimize --no-interaction \
    && composer check-platform-reqs --no-dev \
    && test -s vendor/autoload_runtime.php

FROM node:26-slim AS assets
WORKDIR /app
ENV PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD=1
RUN npm install --global --force yarn@1.22.22
COPY --from=uxsrc /package.json /yarn.lock ./
COPY --from=vendor /var/www/html/vendor ./vendor
RUN yarn install --frozen-lockfile --non-interactive
COPY --from=uxsrc / /app/
RUN yarn build && test -s public/build/entrypoints.json

FROM phpbase AS symfony
ENV APP_ENV=prod APP_DEBUG=0
COPY --from=uxsrc / /var/www/html/
COPY --from=vendor /var/www/html/vendor ./vendor
COPY --from=assets /app/public/build ./public/build
COPY infra/apache/symfony.conf /etc/apache2/sites-available/000-default.conf
COPY infra/apache/symfony.ini /usr/local/etc/php/conf.d/zz-vps.ini
COPY infra/symfony/framework.yaml config/packages/vps_proxy.yaml
COPY infra/symfony/entrypoint.sh /usr/local/bin/vps-entrypoint
COPY infra/symfony/load-secrets.sh /usr/local/bin/vps-load-secrets
COPY infra/symfony/console.sh /usr/local/bin/vps-console
RUN chmod 755 /usr/local/bin/vps-entrypoint /usr/local/bin/vps-console \
    && chmod 644 /usr/local/bin/vps-load-secrets \
    && mkdir -p var/cache var/log var/share var/sessions public/bundles \
    && chown -R www-data:www-data var public/bundles
EXPOSE 80
ENTRYPOINT ["/usr/local/bin/vps-entrypoint"]
CMD ["apache2-foreground"]
