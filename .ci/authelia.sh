# <CLIENT>:<variable holding the plaintext OIDC client secret>
AUTHELIA_OIDC_CLIENTS=(
    GRAFANA:GF_AUTH_GENERIC_OAUTH_CLIENT_SECRET
    SERVICES:SPRING_SECURITY_OAUTH2_CLIENT_REGISTRATION_AUTHELIA_CLIENT_SECRET
    WG_EASY:WG_OAUTH_OIDC_CLIENT_SECRET
)

# <USER> reads AUTHELIA_USER_<USER>_PASSWORD and fills ${AUTHELIA_USER_<USER>_HASH}
AUTHELIA_USERS=(CIAFO GAIAPEEPS OUTSIDEWORX SOUPART)

render_authelia() {
    local client client_hashes="" client_secrets=() entry user user_hashes="" user_passwords=()
    for entry in "${AUTHELIA_OIDC_CLIENTS[@]}"; do
        client="${entry%%:*}"
        hash_into "${entry#*:}" pbkdf2 "AUTHELIA_OIDC_${client}_HASH"
        client_hashes+="\${AUTHELIA_OIDC_${client}_HASH} "
        client_secrets+=("${entry#*:}")
    done
    envsubst "$client_hashes" < authelia.yaml.tpl > authelia.yaml
    for user in "${AUTHELIA_USERS[@]}"; do
        hash_into "AUTHELIA_USER_${user}_PASSWORD" argon2 "AUTHELIA_USER_${user}_HASH"
        user_hashes+="\${AUTHELIA_USER_${user}_HASH} "
        user_passwords+=("AUTHELIA_USER_${user}_PASSWORD")
    done
    envsubst "$user_hashes" < authelia-users.yaml.tpl > authelia-users.yaml
    HASH_AUTHELIA=$(hash_template authelia.yaml.tpl "${client_secrets[@]}")
    HASH_AUTHELIA_USERS=$(hash_template authelia-users.yaml.tpl "${user_passwords[@]}")
    export HASH_AUTHELIA HASH_AUTHELIA_USERS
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
