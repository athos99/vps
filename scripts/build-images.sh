#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/config.sh
if [[ -f .env ]]; then load_config; else load_config .env.example; fi
target=${1:-all}
case "$target" in all|app1|app2|app3|symfony-ux) ;; *) echo "Usage : $0 [all|app1|app2|app3|symfony-ux]" >&2; exit 2;; esac
# PC Windows/WSL et runners GitHub x86_64 ; modifier explicitement si besoin.
platform=${BUILD_PLATFORM:-linux/amd64}
[[ "$platform" == linux/amd64 || "$platform" == linux/arm64 ]] || exit 2
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/uxsrc"
ref=$(tr -d '\r\n' < infra/symfony-ux.ref)
[[ "$ref" =~ ^[0-9a-f]{40}$ ]] || { echo "infra/symfony-ux.ref doit contenir un SHA complet" >&2; exit 2; }

if [[ "$target" == all || "$target" == symfony-ux ]]; then
    if [[ -n "${UX_SOURCE_DIR:-}" ]]; then
        # N'utiliser que les fichiers du commit HEAD du dépôt local, jamais les fichiers hors Git.
        repo=$(realpath "$UX_SOURCE_DIR")
        ref=$(git -C "$repo" rev-parse HEAD)
        [[ "$IMAGE_TAG" == dev ]] || { echo "UX_SOURCE_DIR réservé au tag dev" >&2; exit 2; }
    else
        repo="$tmp/repo"
        git init --quiet "$repo"
        git -C "$repo" remote add origin https://github.com/athos99/symfony-ux.git
        git -C "$repo" fetch --quiet --depth=1 origin "$ref"
        [[ "$(git -C "$repo" rev-parse FETCH_HEAD)" == "$ref" ]] || exit 1
    fi
    echo "Symfony UX : commit $ref"
    # Liste blanche de fichiers du projet actuel, pas de .git, .env.local,
    # vendor/, node_modules/, fichiers hors Git, tests ou configuration Render.
    git -C "$repo" archive "$ref" -- .env.dist composer.json composer.lock symfony.lock package.json yarn.lock vite.config.js assets bin config migrations public src templates translations | tar -xf - -C "$tmp/uxsrc"
    # Écarter aussi les éventuels artefacts et secrets versionnés par erreur.
    rm -rf "$tmp/uxsrc/config/secrets" "$tmp/uxsrc/public/build" "$tmp/uxsrc/public/bundles"
    find "$tmp/uxsrc" -type f \( -name '.env' -o -name '.env.*' -o -name '*.pem' -o -name '*.key' \) ! -path "$tmp/uxsrc/.env.dist" -delete
    # Pas de liens symboliques vers l'extérieur du contexte.
    if find "$tmp/uxsrc" -type l -print -quit | grep -q .; then
        echo "Lien symbolique inattendu dans les sources Symfony : vérifier le commit." >&2; exit 1
    fi
fi

build_demo() {
    local app=$1
    docker buildx build --load --pull --platform "$platform" \
        --build-context "uxsrc=$tmp/uxsrc" --target demo \
        --build-arg "APP=$app" \
        --label "org.opencontainers.image.source=https://github.com/athos99/vps" \
        -t "$IMAGE_PREFIX-$app:$IMAGE_TAG" .
}
build_ux() {
    docker buildx build --load --pull --platform "$platform" \
        --build-context "uxsrc=$tmp/uxsrc" --target symfony \
        --label "org.opencontainers.image.source=https://github.com/athos99/vps" \
        --label "org.opencontainers.image.revision=$ref" \
        -t "$IMAGE_PREFIX-symfony-ux:$IMAGE_TAG" .
}
case "$target" in
    all) for app in app1 app2 app3; do build_demo "$app"; done; build_ux;;
    symfony-ux) build_ux;;
    *) build_demo "$target";;
esac
