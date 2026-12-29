#!/bin/bash
# À lancer sur Debian 13, après lecture. Ne supprime aucun paquet ni volume.
set -euo pipefail
[[ $(id -u) == 0 ]] || { echo "Exécuter avec sudo." >&2; exit 1; }
. /etc/os-release
[[ "$ID" == debian && "$VERSION_CODENAME" == trixie ]] || { echo "Ce script cible Debian 13 (trixie)." >&2; exit 1; }
apt-get update
apt-get install -y ca-certificates curl git openssl apache2-utils unzip util-linux
if command -v docker >/dev/null && docker compose version >/dev/null 2>&1 && docker buildx version >/dev/null 2>&1; then
    echo "Docker, Compose et Buildx déjà présents ; aucune réinstallation."
    docker info >/dev/null || { echo "Démarrer ou vérifier le daemon Docker." >&2; exit 1; }
    exit 0
fi
for pkg in docker.io docker-compose docker-doc podman-docker containerd runc; do
    if dpkg-query -W -f='${db:Status-Abbrev}' "$pkg" 2>/dev/null | grep -q '^ii'; then
        echo "Paquet potentiellement concurrent : $pkg. Examiner la documentation Docker avant de le remplacer." >&2
        exit 1
    fi
done
install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/debian/gpg -o /etc/apt/keyrings/docker.asc
chmod a+r /etc/apt/keyrings/docker.asc
cat > /etc/apt/sources.list.d/docker.sources <<SOURCES
Types: deb
URIs: https://download.docker.com/linux/debian
Suites: trixie
Components: stable
Architectures: $(dpkg --print-architecture)
Signed-By: /etc/apt/keyrings/docker.asc
SOURCES
apt-get update
apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
systemctl enable --now docker
docker version
docker compose version
docker buildx version
