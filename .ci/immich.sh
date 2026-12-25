hash_immich() {
    HASH_IMMICH=$(hash_template immich.json.tpl IMMICH_OAUTH_CLIENT_SECRET)
    export HASH_IMMICH
}

render_immich() {
    if [ -z "$IMMICH_OAUTH_CLIENT_SECRET" ]; then
        fail "IMMICH_OAUTH_CLIENT_SECRET is not set in .env"
    fi
    envsubst '${IMMICH_OAUTH_CLIENT_SECRET}' < immich.json.tpl
}
