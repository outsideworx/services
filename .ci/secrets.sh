create_secrets() {
    local wg_metrics_token
    if ! docker secret inspect wg_metrics_token > /dev/null 2>&1; then
        wg_metrics_token=$(openssl rand -base64 32)
        echo "wg_metrics_token: $wg_metrics_token"
        echo "$wg_metrics_token" | docker secret create wg_metrics_token -
    fi
    if ! docker secret inspect rsa_private_key > /dev/null 2>&1; then
        openssl genrsa 4096 | docker secret create rsa_private_key -
    fi
    create_authelia_secrets
}
