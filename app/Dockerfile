FROM drupal:11.3.23-php8.4-apache

ENV COMPOSER_ALLOW_SUPERUSER=1 \
    PATH="/opt/drupal/vendor/bin:${PATH}"

WORKDIR /opt/drupal

RUN composer require --no-interaction --no-progress drush/drush:13.8.1 \
    && mkdir -p /opt/drupal/web/sites/default/files \
    && cp /opt/drupal/web/sites/default/default.settings.php /opt/drupal/web/sites/default/settings.php \
    && chown -R www-data:www-data /opt/drupal/web/sites/default

COPY settings.php /opt/drupal/web/sites/default/settings.php
COPY healthz.html /opt/drupal/web/healthz.html
COPY drupal-entrypoint.sh /usr/local/bin/drupal-entrypoint
COPY initialize-site.php /usr/local/bin/initialize-site.php
RUN chmod 0755 /usr/local/bin/drupal-entrypoint /usr/local/bin/initialize-site.php

ENTRYPOINT ["/usr/local/bin/drupal-entrypoint"]
CMD ["apache2-foreground"]
