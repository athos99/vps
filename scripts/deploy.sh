#!/bin/bash
# Déploie un ensemble de quatre images publiées et tente un retour arrière.
set -euo pipefail
cd "$(dirname "$0")/.."
[[ $# == 1 && "$1" =~ ^[0-9a-f]{40}$ ]] || { echo "Usage : $0 SHA_GITHUB_COMPLET" >&2; exit 2; }
requested=$1
exec 9>.deploy.lock
flock -w 300 9 || { echo "Déploiement déjà en cours" >&2; exit 1; }
source scripts/config.sh
load_config
[[ "$IMAGE_PREFIX" == ghcr.io/athos99/vps-pg ]] || { echo "Déploiement GHCR : configurer IMAGE_PREFIX=ghcr.io/athos99/vps-pg" >&2; exit 2; }
prior=$IMAGE_TAG
apps=(app1 app2 app3 symfony-ux)
export IMAGE_TAG="$requested"
docker compose config --quiet
docker compose pull "${apps[@]}"
if docker compose up -d --pull missing --wait --wait-timeout 180 && VPS_CHECK_IMAGE_TAG="$requested" bash scripts/check.sh; then
    temp=$(mktemp .env.XXXXXX)
    trap 'rm -f "$temp"' EXIT
    chmod 600 "$temp"
    sed "s/^IMAGE_TAG=.*/IMAGE_TAG=$requested/" .env > "$temp"
    mv "$temp" .env
    echo "Version déployée : $requested"
else
    echo "Échec du démarrage ou de la recette." >&2
    available=1
    if [[ "$prior" == "$requested" ]]; then available=0; fi
    for app in "${apps[@]}"; do
        docker image inspect "$IMAGE_PREFIX-$app:$prior" >/dev/null 2>&1 || available=0
    done
    if [[ "$available" == 1 ]]; then
        export IMAGE_TAG="$prior"
        echo "Retour aux images $prior"
        docker compose up -d --pull never --wait --wait-timeout 180 && VPS_CHECK_IMAGE_TAG="$prior" bash scripts/check.sh || echo "Retour arrière en échec : intervention nécessaire" >&2
    else
        echo "Aucune version précédente disponible ; vérifier les journaux." >&2
    fi
    exit 1
fi
