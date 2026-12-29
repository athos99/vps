<?php
declare(strict_types=1);
$name = 'app3';
try {
    $password = trim(file_get_contents(getenv('DB_PASSWORD_FILE')));
    $key = trim(file_get_contents(getenv('APP_SECRET_FILE')));
    if (strlen($key) !== 64) {
        throw new RuntimeException();
    }
    $pdo = new PDO("pgsql:host=postgres;port=5432;dbname=$name;connect_timeout=4", $name, $password,
        [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]);
    if ($pdo->query('SELECT current_database()')->fetchColumn() !== $name) {
        throw new RuntimeException();
    }
} catch (Throwable $error) {
    http_response_code(503);
    exit('Service indisponible');
}
if (parse_url($_SERVER['REQUEST_URI'], PHP_URL_PATH) === '/health') {
    header('Content-Type: text/plain');
    exit("OK $name");
}
?>
<!doctype html>
<html lang="fr"><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>Site 3 · Genève</title>
<style>
body{background:#f6f4ed;color:#122d37;font:1.1rem system-ui;margin:12vh 9vw}
main{border-top:6px solid #a94228;padding-top:2rem}
h1{font:clamp(3rem,9vw,8rem) Georgia;letter-spacing:-.05em;margin:10vh 0 1rem}
small{letter-spacing:.16em;color:#a94228}span{color:#a94228}
</style>
<main><small>GENÈVE &nbsp; / &nbsp; SITE 03</small>
<h1>Les sommets</h1><p>Bienvenue sur le site 3.</p>
<p><span>●</span> PHP et PostgreSQL opérationnels</p></main></html>
