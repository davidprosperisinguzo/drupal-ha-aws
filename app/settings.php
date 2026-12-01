<?php

/**
 * Runtime database settings for the containerized assignment site.
 */
$databases['default']['default'] = [
  'database' => getenv('DRUPAL_DB_NAME'),
  'username' => getenv('DRUPAL_DB_USERNAME'),
  'password' => getenv('DRUPAL_DB_PASSWORD'),
  'host' => getenv('DRUPAL_DB_HOST'),
  'port' => '3306',
  'driver' => 'mysql',
  'prefix' => '',
  'namespace' => 'Drupal\\mysql\\Driver\\Database\\mysql',
  'autoload' => 'core/modules/mysql/src/Driver/Database/mysql/',
];

$settings['hash_salt'] = getenv('DRUPAL_HASH_SALT');
$settings['file_public_path'] = 'sites/default/files';
$trusted_host = preg_quote(getenv('DRUPAL_TRUSTED_HOST') ?: '', '/');
$settings['trusted_host_patterns'] = ['^' . $trusted_host . '$'];
$settings['config_sync_directory'] = '../config/sync';
