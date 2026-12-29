#!/bin/sh
set -eu
cd /var/www/html
. /usr/local/bin/vps-load-secrets
exec runuser -u www-data -- php -d memory_limit=256M bin/console "$@"
