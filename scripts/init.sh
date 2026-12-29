#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
umask 077
[[ -f .env ]] || cp .env.example .env
chmod 600 .env
source scripts/config.sh
load_config
mkdir -p secrets
chmod 700 secrets
required=(db_admin db_app1 db_app2 db_app3 db_symfony_ux key_app1 key_app2 key_app3 key_symfony_ux)
if [[ -f secrets/.initialized ]]; then
    for key in "${required[@]}" symfony_http_password symfony_auth; do
        [[ -f "secrets/$key" ]] || { echo "Secret existant manquant : $key. Restaurer la sauvegarde, ne pas régénérer." >&2; exit 1; }
    done
fi
for key in "${required[@]}" symfony_http_password; do
    f="secrets/$key"
    [[ -f "$f" ]] || openssl rand -hex 32 > "$f"
    grep -Eq '^[a-f0-9]{64}$' "$f" || { echo "Format invalide : $key" >&2; exit 1; }
    chmod 444 "$f"
done
chmod 600 secrets/symfony_http_password
for key in openrouter_key kilocode_key opencode_key qwen36_key qwen38_key; do
    f="secrets/$key"
    [[ -f "$f" ]] || touch "$f"
    chmod 444 "$f"
done
if [[ ! -s secrets/symfony_auth ]]; then
    command -v htpasswd >/dev/null || { echo "Installer apache2-utils (htpasswd)" >&2; exit 1; }
    tmp=$(mktemp secrets/.auth.XXXXXX)
    trap 'rm -f "$tmp"' EXIT
    htpasswd -niBC 10 user < secrets/symfony_http_password | sed 's/^user:/user /' > "$tmp"
    grep -Eq '^user \$2[aby]\$[0-9]{2}\$[./A-Za-z0-9]{53}$' "$tmp" || { echo "Hash bcrypt invalide" >&2; exit 1; }
    mv "$tmp" secrets/symfony_auth
fi
chmod 444 secrets/symfony_auth
touch secrets/.initialized
echo "Configuration et secrets prêts. Le mot de passe HTTP Symfony est dans secrets/symfony_http_password."
