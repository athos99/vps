# À sourcer. Ne jamais activer set -x.
APP_SECRET=$(cat /run/secrets/key_symfony_ux)
db_password=$(cat /run/secrets/db_symfony_ux)
case "$db_password" in ''|*[!0-9a-f]*) echo "Secret PostgreSQL absent ou invalide" >&2; exit 1;; esac
[ "${#db_password}" -eq 64 ] && [ "${#APP_SECRET}" -eq 64 ] || exit 1
DATABASE_URL="postgresql://symfony_ux:${db_password}@postgres:5432/symfony_ux?serverVersion=16&charset=utf8"
unset db_password
OPENROUTER_KEY=$(cat /run/secrets/openrouter_key)
KILOCODE_KEY=$(cat /run/secrets/kilocode_key)
OPENCODE_KEY=$(cat /run/secrets/opencode_key)
QWEN36_KEY=$(cat /run/secrets/qwen36_key)
QWEN38_KEY=$(cat /run/secrets/qwen38_key)
export APP_SECRET DATABASE_URL OPENROUTER_KEY KILOCODE_KEY OPENCODE_KEY QWEN36_KEY QWEN38_KEY
