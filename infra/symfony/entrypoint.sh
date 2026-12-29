#!/bin/sh
set -eu
cd /var/www/html
. /usr/local/bin/vps-load-secrets
mkdir -p var/cache var/log var/sessions var/share public/bundles
chown www-data:www-data var/cache var/log var/sessions var/share public/bundles
runuser -u www-data -- php -d memory_limit=256M bin/console assets:install public --env=prod --no-debug --no-interaction
runuser -u www-data -- php -d memory_limit=256M bin/console cache:clear --env=prod --no-debug --no-interaction
exec docker-php-entrypoint "$@"
