<?php
declare(strict_types=1);
// Lu via STDIN par php dans le conteneur ; pas une page web.
$name = $argv[1] ?? '';
if (!in_array($name, ['app1', 'app2', 'app3', 'symfony_ux'], true)) {
    exit(2);
}
$password = trim(file_get_contents('/run/secrets/db_'.$name));
try {
    $pdo = new PDO("pgsql:host=postgres;port=5432;dbname=$name;connect_timeout=4", $name, $password, [
        PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
    ]);
    if ($pdo->query('SELECT current_database()')->fetchColumn() !== $name) {
        throw new RuntimeException();
    }
    $other = $pdo->query("SELECT count(*) FROM pg_database WHERE datname <> current_database() AND datname IN ('app1','app2','app3','symfony_ux') AND has_database_privilege(current_user, datname, 'CONNECT')")->fetchColumn();
    $admin = $pdo->query("SELECT count(*) FROM pg_roles WHERE rolname = current_user AND (rolsuper OR rolcreatedb OR rolcreaterole)")->fetchColumn();
    if ((int)$other !== 0 || (int)$admin !== 0) {
        throw new RuntimeException();
    }
    echo "PostgreSQL : $name OK, bases isolées.\n";
} catch (Throwable $e) {
    fwrite(STDERR, "Échec SQL ou isolation : $name\n");
    exit(1);
}
