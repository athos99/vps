#!/bin/bash
# L'image officielle source les scripts non exécutables au premier démarrage.
(
set -euo pipefail
for name in app1 app2 app3 symfony_ux; do
    password=$(cat "/run/secrets/db_$name")
    [[ "$password" =~ ^[a-f0-9]{64}$ ]] || { echo "Secret invalide pour $name" >&2; exit 1; }
    # Le nom provient de la liste fixe, le mot de passe est hexadécimal.
    psql --username "$POSTGRES_USER" --dbname postgres --set ON_ERROR_STOP=1 --quiet <<SQL
CREATE ROLE $name LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION CONNECTION LIMIT 8 PASSWORD '$password';
CREATE DATABASE $name OWNER $name;
REVOKE ALL ON DATABASE $name FROM PUBLIC;
GRANT CONNECT ON DATABASE $name TO $name;
SQL
    unset password
done
psql --username "$POSTGRES_USER" --dbname postgres --set ON_ERROR_STOP=1 --quiet <<'SQL'
REVOKE CONNECT ON DATABASE postgres FROM PUBLIC;
REVOKE CONNECT ON DATABASE template1 FROM PUBLIC;
SQL
)
