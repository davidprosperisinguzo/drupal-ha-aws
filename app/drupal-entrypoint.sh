#!/bin/bash
set -euo pipefail

install -d -o www-data -g www-data -m 0775 /opt/drupal/web/sites/default/files
if [ -n "${DRUPAL_DB_HOST:-}" ]; then
  php /usr/local/bin/initialize-site.php
fi

exec docker-php-entrypoint "$@"
