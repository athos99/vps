# À sourcer depuis un script Bash. Ne pas exécuter le contenu de .env.
load_config() {
    local file="${1:-.env}" line key value
    local -A seen=()
    [[ -f "$file" ]] || { echo "Configuration absente : $file (lancer scripts/init.sh)" >&2; return 1; }
    while IFS= read -r line || [[ -n "$line" ]]; do
        line=${line%$'\r'}
        [[ -z "$line" || "$line" == \#* ]] && continue
        [[ "$line" == *=* ]] || { echo "Ligne de configuration invalide" >&2; return 1; }
        key=${line%%=*}; value=${line#*=}
        case "$key" in
            BASE_DOMAIN|SITE_SCHEME|WEB_BIND|PUBLIC_PORT_SUFFIX|IMAGE_PREFIX|IMAGE_TAG) ;;
            *) echo "Variable inconnue : $key" >&2; return 1;;
        esac
        [[ ! -v seen[$key] ]] || { echo "Variable répétée : $key" >&2; return 1; }
        seen[$key]=1
        export "$key=$value"
    done < "$file"
    for key in BASE_DOMAIN SITE_SCHEME WEB_BIND PUBLIC_PORT_SUFFIX IMAGE_PREFIX IMAGE_TAG; do
        [[ -v seen[$key] ]] || { echo "Variable manquante : $key" >&2; return 1; }
    done
    [[ "$BASE_DOMAIN" =~ ^[a-z0-9]([a-z0-9-]*[a-z0-9])?(\.[a-z0-9]([a-z0-9-]*[a-z0-9])?)*$ ]] || { echo "BASE_DOMAIN invalide" >&2; return 1; }
    [[ "$SITE_SCHEME" == http || "$SITE_SCHEME" == https ]] || { echo "SITE_SCHEME invalide" >&2; return 1; }
    [[ "$WEB_BIND" == 0.0.0.0 || "$WEB_BIND" == 127.0.0.1 ]] || { echo "WEB_BIND : utiliser 0.0.0.0 ou 127.0.0.1" >&2; return 1; }
    [[ "$PUBLIC_PORT_SUFFIX" =~ ^(:[0-9]{1,5})?$ ]] || { echo "PUBLIC_PORT_SUFFIX invalide" >&2; return 1; }
    if [[ -n "$PUBLIC_PORT_SUFFIX" ]]; then
        local port=${PUBLIC_PORT_SUFFIX#:}
        (( 10#$port >= 1 && 10#$port <= 65535 )) || { echo "Port invalide" >&2; return 1; }
    fi
    if [[ "$SITE_SCHEME" == https && -n "$PUBLIC_PORT_SUFFIX" ]]; then echo "HTTPS public : laisser PUBLIC_PORT_SUFFIX vide" >&2; return 1; fi
    if [[ "$BASE_DOMAIN" == test && "$SITE_SCHEME" == https ]]; then echo "Utiliser HTTP pour .test" >&2; return 1; fi
    if [[ "$BASE_DOMAIN" != test && "$WEB_BIND" == 0.0.0.0 && "$SITE_SCHEME" != https ]]; then echo "Pour un domaine public utiliser HTTPS" >&2; return 1; fi
    [[ "$IMAGE_PREFIX" =~ ^[a-z0-9][a-z0-9._/-]*[a-z0-9]$ && "$IMAGE_PREFIX" == */* ]] || { echo "IMAGE_PREFIX invalide" >&2; return 1; }
    [[ "$IMAGE_TAG" =~ ^[A-Za-z0-9_][A-Za-z0-9_.-]{0,127}$ ]] || { echo "IMAGE_TAG invalide" >&2; return 1; }
}
