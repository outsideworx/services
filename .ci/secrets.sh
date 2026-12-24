# Every secret is created once under its final name and never touched again.
# Secrets derived from inputs carry a hash of those inputs in the name, so changed
# inputs mean a new name, which is created on the next --secrets run.
secret_names() {
    echo "authelia-${HASH_AUTHELIA}"
    echo "authelia-users-${HASH_AUTHELIA_USERS}"
    echo "immich-${HASH_IMMICH}"
    echo rsa_private_key
    echo wg_metrics_token
}

create_secrets() {
    set -o pipefail
    hash_authelia
    hash_immich
    ensure_secret "authelia-${HASH_AUTHELIA}" render_clients
    ensure_secret "authelia-users-${HASH_AUTHELIA_USERS}" render_users
    ensure_secret "immich-${HASH_IMMICH}" render_immich
    ensure_secret rsa_private_key openssl genrsa 4096
    ensure_secret wg_metrics_token generate_wg_metrics_token
}

check_secrets() {
    local name
    hash_authelia
    hash_immich
    for name in $(secret_names); do
        if ! secret_exists "$name"; then
            fail "$name is missing, run ./deploy.sh --secrets first"
        fi
    done
}

# ensure_secret <name> <command...>: the command prints the secret value to stdout
ensure_secret() {
    local name="$1" value
    shift
    if secret_exists "$name"; then
        return 0
    fi
    value=$("$@")
    if [ -z "$value" ]; then
        fail "could not generate $name"
    fi
    printf '%s\n' "$value" | docker secret create "$name" - > /dev/null
}

generate_wg_metrics_token() {
    local token
    token=$(openssl rand -base64 32)
    echo "wg_metrics_token: $token" >&2
    echo "$token"
}

secret_exists() {
    docker secret inspect "$1" > /dev/null 2>&1
}
