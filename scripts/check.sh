#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/config.sh
load_config
# Pendant un déploiement, .env conserve l'ancien tag jusqu'à la fin du contrôle.
if [[ -n "${VPS_CHECK_IMAGE_TAG:-}" ]]; then
    [[ "$VPS_CHECK_IMAGE_TAG" =~ ^[A-Za-z0-9_][A-Za-z0-9_.-]{0,127}$ ]] || exit 2
    export IMAGE_TAG="$VPS_CHECK_IMAGE_TAG"
fi
port=80
[[ "$SITE_SCHEME" != https ]] || port=443
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

request() {
    local host=$1; shift
    curl -sS --noproxy '*' --max-time 10 --resolve "$host:$port:127.0.0.1" "$@"
}
check_demo() {
    local app=$1 host body
    host="$app.$BASE_DOMAIN"
    body=$(request "$host" -f "$SITE_SCHEME://$host/health") || return 1
    [[ "$body" == "OK $app" ]]
}
check_ux() {
    local host="symfony-ux.$BASE_DOMAIN" base code asset
    base="$SITE_SCHEME://$host"
    code=$(request "$host" -o /dev/null -w '%{http_code}' "$base/") || return 1
    [[ "$code" == 401 ]] || return 1
    # Passer les identifiants à curl via un fichier local protégé, pas la ligne de commande.
    printf 'user = "user:%s"\n' "$(cat secrets/symfony_http_password)" > "$tmp/curl.conf"
    chmod 600 "$tmp/curl.conf"
    request "$host" --config "$tmp/curl.conf" -f "$base/" -o "$tmp/home.html" || return 1
    grep -qi 'symfony base' "$tmp/home.html" || return 1
    asset=$(grep -oE '/build/[^" ]+\.(css|m?js)' "$tmp/home.html" | head -n 1 || true)
    [[ -n "$asset" ]] || return 1
    request "$host" --config "$tmp/curl.conf" -f "$base$asset" -o /dev/null || return 1
    for page in test_stimulus test_tailwind; do
        request "$host" --config "$tmp/curl.conf" -f "$base/$page" -o /dev/null || return 1
    done
}
ok=0
for round in {1..30}; do
    if check_demo app1 && check_demo app2 && check_demo app3 && check_ux; then ok=1; break; fi
    sleep 3
done
[[ "$ok" == 1 ]] || { echo "Échec du contrôle HTTP, authentification ou assets" >&2; exit 1; }
docker compose exec -T caddy caddy validate --config /etc/caddy/Caddyfile --adapter caddyfile
for app in app1 app2 app3 symfony-ux; do
    db=${app//-/_}
    docker compose exec -T "$app" php /dev/stdin "$db" < scripts/check-db.php
done
echo "Les quatre applications, les assets, Caddy et les quatre bases PostgreSQL sont opérationnels."
