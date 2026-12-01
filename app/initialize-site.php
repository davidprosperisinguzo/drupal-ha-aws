<?php

$required = [
  'DRUPAL_DB_HOST',
  'DRUPAL_DB_NAME',
  'DRUPAL_DB_USERNAME',
  'DRUPAL_DB_PASSWORD',
  'DRUPAL_ADMIN_USERNAME',
  'DRUPAL_ADMIN_PASSWORD',
  'DRUPAL_ADMIN_EMAIL',
];
foreach ($required as $name) {
  if (getenv($name) === false || getenv($name) === '') {
    fwrite(STDERR, "Missing required Drupal setting: {$name}\n");
    exit(1);
  }
}

$adminPassword = getenv('DRUPAL_ADMIN_PASSWORD');
if (strlen($adminPassword) < 8) {
  fwrite(STDERR, "DRUPAL_ADMIN_PASSWORD must be at least 8 characters.\n");
  exit(1);
}

$dsn = sprintf(
  'mysql:host=%s;port=3306;dbname=%s;charset=utf8mb4',
  getenv('DRUPAL_DB_HOST'),
  getenv('DRUPAL_DB_NAME')
);

for ($attempt = 1; $attempt <= 30; $attempt++) {
  try {
    $pdo = new PDO($dsn, getenv('DRUPAL_DB_USERNAME'), getenv('DRUPAL_DB_PASSWORD'), [
      PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
      PDO::ATTR_TIMEOUT => 5,
    ]);
    break;
  } catch (Throwable $exception) {
    if ($attempt === 30) {
      fwrite(STDERR, "Database did not become available after 30 attempts.\n");
      exit(1);
    }
    sleep(5);
  }
}

$lock = $pdo->query("SELECT GET_LOCK('drupal_initial_install', 300)")->fetchColumn();
if ((int) $lock !== 1) {
  fwrite(STDERR, "Could not obtain the database installation lock.\n");
  exit(1);
}

try {
  $installed = $pdo->query("SHOW TABLES LIKE 'key_value'")->fetchColumn();
  if (!$installed) {
    $command = [
      '/root/.composer/vendor/bin/drush',
      '--root=/opt/drupal/web',
      'site:install',
      'standard',
      '--yes',
      '--site-name=Drupal High Availability Demo',
      '--account-name=' . getenv('DRUPAL_ADMIN_USERNAME'),
      '--account-pass=' . getenv('DRUPAL_ADMIN_PASSWORD'),
      '--account-mail=' . getenv('DRUPAL_ADMIN_EMAIL'),
    ];
    $process = proc_open($command, [STDIN, STDOUT, STDERR], $pipes);
    if (!is_resource($process) || proc_close($process) !== 0) {
      fwrite(STDERR, "Drush could not complete the initial Drupal installation.\n");
      exit(1);
    }
  }
} finally {
  $pdo->query("SELECT RELEASE_LOCK('drupal_initial_install')");
}
