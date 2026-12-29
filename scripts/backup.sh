#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
umask 077
dest=${1:?Usage : scripts/backup.sh /chemin/prive}
mkdir -p "$dest"
stamp=$(date -u +%Y%m%dT%H%M%SZ)
dest=$(realpath "$dest")/$stamp
mkdir -m 700 "$dest"
for db in app1 app2 app3 symfony_ux; do
    docker compose exec -T postgres pg_dump -U postgres -d "$db" -Fc > "$dest/$db.dump"
    docker compose exec -T postgres pg_restore --list < "$dest/$db.dump" > /dev/null
done
echo "Les quatre dumps sont dans $dest. Sauvegarder les secrets et volumes séparément, puis copier/chiffrer hors du VPS."
