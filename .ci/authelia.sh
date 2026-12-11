# <CLIENT>:<variable holding the plaintext OIDC client secret>
AUTHELIA_OIDC_CLIENTS=(
    GRAFANA:GF_AUTH_GENERIC_OAUTH_CLIENT_SECRET
    SERVICES:SPRING_SECURITY_OAUTH2_CLIENT_REGISTRATION_AUTHELIA_CLIENT_SECRET
    WG_EASY:WG_OAUTH_OIDC_CLIENT_SECRET
)

# <USER> reads AUTHELIA_USER_<USER>_PASSWORD and fills ${AUTHELIA_USER_<USER>_HASH}
AUTHELIA_USERS=(CIAFO GAIAPEEPS OUTSIDEWORX SOUPART)

create_authelia_secrets() {
    hash_authelia
    if ! docker secret inspect "authelia-${HASH_AUTHELIA}" > /dev/null 2>&1; then
        render_clients
        docker secret create "authelia-${HASH_AUTHELIA}" authelia.yaml > /dev/null
    fi
    if ! docker secret inspect "authelia-users-${HASH_AUTHELIA_USERS}" > /dev/null 2>&1; then
        render_users
        docker secret create "authelia-users-${HASH_AUTHELIA_USERS}" authelia-users.yaml > /dev/null
    fi
}

check_authelia_secrets() {
    hash_authelia
    if ! docker secret inspect "authelia-${HASH_AUTHELIA}" > /dev/null 2>&1; then
        fail "authelia-${HASH_AUTHELIA} is missing, run ./deploy.sh --secrets first"
    fi
    if ! docker secret inspect "authelia-users-${HASH_AUTHELIA_USERS}" > /dev/null 2>&1; then
        fail "authelia-users-${HASH_AUTHELIA_USERS} is missing, run ./deploy.sh --secrets first"
    fi
}

hash_authelia() {
    local client_secrets=() entry user user_passwords=()
    for entry in "${AUTHELIA_OIDC_CLIENTS[@]}"; do
        client_secrets+=("${entry#*:}")
    done
    for user in "${AUTHELIA_USERS[@]}"; do
        user_passwords+=("AUTHELIA_USER_${user}_PASSWORD")
    done
    HASH_AUTHELIA=$(hash_template authelia.yaml.tpl "${client_secrets[@]}")
    HASH_AUTHELIA_USERS=$(hash_template authelia-users.yaml.tpl "${user_passwords[@]}")
    export HASH_AUTHELIA HASH_AUTHELIA_USERS
}

render_clients() {
    local client client_hashes="" entry
    for entry in "${AUTHELIA_OIDC_CLIENTS[@]}"; do
        client="${entry%%:*}"
        hash_into "${entry#*:}" pbkdf2 "AUTHELIA_OIDC_${client}_HASH"
        client_hashes+="\${AUTHELIA_OIDC_${client}_HASH} "
    done
    envsubst "$client_hashes" < authelia.yaml.tpl > authelia.yaml
}

render_users() {
    local user user_hashes=""
    for user in "${AUTHELIA_USERS[@]}"; do
        hash_into "AUTHELIA_USER_${user}_PASSWORD" argon2 "AUTHELIA_USER_${user}_HASH"
        user_hashes+="\${AUTHELIA_USER_${user}_HASH} "
    done
    envsubst "$user_hashes" < authelia-users.yaml.tpl > authelia-users.yaml
}

hash_into() {
    local digest variable="$1"
    if [ -z "${!variable}" ]; then
        fail "$variable is not set in .env"
    fi
    digest=$(docker run --rm authelia/authelia:4.37 authelia crypto hash generate "$2" --password "${!variable}" \
        | sed -n 's/^Digest: //p')
    if [ -z "$digest" ]; then
        fail "could not hash $variable"
    fi
    export "$3=$digest"
}
