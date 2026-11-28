#!/bin/bash

set -e

for arg in "${@:2}"; do
    if [ "$arg" == "--host" ]; then
        echo "Error: --host must be the first parameter"
        exit 1
    fi
done

if [ "$1" == "--host" ]; then
    if [ -z "$2" ]; then
        echo "Error: --host requires a target (e.g. user@server)"
        exit 1
    fi
    # Only --network is self-contained: --secrets must run on the Swarm manager
    # it targets, and the deployment needs the repo's config files and .env.
    if [ "$3" != "--network" ]; then
        echo "Error: --host only supports --network (e.g. --host user@server --network <IP>)"
        exit 1
    fi
    HOST="$2"
    shift 2
    SCRIPT_NAME=$(basename "$0")
    scp "$0" "$HOST:~/$SCRIPT_NAME"
    ssh "$HOST" "cd ~ && ./$SCRIPT_NAME $(printf '%q ' "$@")"
    exit 0
fi

if [ "$1" == "--network" ]; then
    if [ -n "$3" ]; then
        echo "Error: Unknown parameter: '$3'"
        exit 1
    fi
    if [ -n "$2" ]; then
        # Required open ports:
        # 2377/tcp      - communication with and between manager nodes
        # 7946          - overlay network node discovery
        # 4789/udp      - overlay network traffic (configurable)
        # 51820/udp     - WireGuard tunnel (host mode, public)
        docker swarm init --advertise-addr "$2"
    else
        echo "Warning: no IP address provided, skipping swarm init"
    fi
    for network in edge outsideworx; do
        if ! docker network inspect "$network" > /dev/null 2>&1; then
            docker network create -d overlay --attachable "$network"
        fi
    done
    cat <<-EOF > /etc/modules-load.d/wg-easy.conf
			ip_tables
			iptable_nat
			ip6_tables
			ip6table_nat
		EOF
    systemctl restart systemd-modules-load.service
    exit 0
fi

hash_password() {
    docker run --rm authelia/authelia:4.37 authelia crypto hash generate "$1" --password "$2" | sed -n 's/^Digest: //p'
}

set -a; source .env; set +a

if [ "$1" == "--secrets" ]; then
    if ! docker secret inspect wg_metrics_token > /dev/null 2>&1; then
        wg_metrics_token=$(openssl rand -base64 32)
        echo "wg_metrics_token: $wg_metrics_token"
        echo "$wg_metrics_token" | docker secret create wg_metrics_token -
    fi
    if ! docker secret inspect rsa_private_key > /dev/null 2>&1; then
        openssl genrsa 4096 | docker secret create rsa_private_key -
    fi
    for entry in grafana:GF_AUTH_GENERIC_OAUTH_CLIENT_SECRET \
                 services:SPRING_SECURITY_OAUTH2_CLIENT_REGISTRATION_AUTHELIA_CLIENT_SECRET \
                 wg-easy:WG_OAUTH_OIDC_CLIENT_SECRET; do
        client="${entry%%:*}"
        variable="${entry#*:}"
        if [ -z "${!variable}" ]; then
            echo "Error: $variable is not set in .env"
            exit 1
        fi
        secret_name="authelia-oidc-$client-$(printf '%s' "${!variable}" | sha256sum | cut -c1-8)"
        if docker secret inspect "$secret_name" > /dev/null 2>&1; then
            continue
        fi
        hash=$(hash_password pbkdf2 "${!variable}")
        if [ -z "$hash" ]; then
            echo "Error: could not hash $variable"
            exit 1
        fi
        printf '%s' "$hash" | docker secret create "$secret_name" -
    done
    exit 0
fi

if [ -n "$1" ]; then
    echo "Error: Unknown parameter: '$1'"
    exit 1
fi

trap 'rm -f authelia-users.yaml' EXIT
for entry in GRAFANA:GF_AUTH_GENERIC_OAUTH_CLIENT_SECRET \
             SERVICES:SPRING_SECURITY_OAUTH2_CLIENT_REGISTRATION_AUTHELIA_CLIENT_SECRET \
             WG_EASY:WG_OAUTH_OIDC_CLIENT_SECRET; do
    variable="${entry#*:}"
    if [ -z "${!variable}" ]; then
        echo "Error: $variable is not set in .env"
        exit 1
    fi
    export "HASH_AUTHELIA_OIDC_${entry%%:*}=$(printf '%s' "${!variable}" | sha256sum | cut -c1-8)"
done
for user in CIAFO GAIAPEEPS OUTSIDEWORX SOUPART; do
    variable="AUTHELIA_USER_${user}_PASSWORD"
    if [ -z "${!variable}" ]; then
        echo "Error: $variable is not set in .env"
        exit 1
    fi
    hash=$(hash_password argon2 "${!variable}")
    if [ -z "$hash" ]; then
        echo "Error: could not hash $variable"
        exit 1
    fi
    export "AUTHELIA_USER_${user}_HASH=$hash"
done
envsubst '${AUTHELIA_USER_CIAFO_HASH} ${AUTHELIA_USER_GAIAPEEPS_HASH} ${AUTHELIA_USER_OUTSIDEWORX_HASH} ${AUTHELIA_USER_SOUPART_HASH}' \
    < authelia-users.yaml.tpl > authelia-users.yaml

export HASH_AUTHELIA=$(sha256sum authelia.yaml | cut -c1-8)
export HASH_AUTHELIA_USERS=$(printf '%s' "$AUTHELIA_USER_CIAFO_PASSWORD$AUTHELIA_USER_GAIAPEEPS_PASSWORD$AUTHELIA_USER_OUTSIDEWORX_PASSWORD$AUTHELIA_USER_SOUPART_PASSWORD" | sha256sum | cut -c1-8)
export HASH_GRAFANA=$(sha256sum grafana.ini | cut -c1-8)
export HASH_LOGO=$(sha256sum logo.png | cut -c1-8)
export HASH_LOKI=$(sha256sum loki.yaml | cut -c1-8)
export HASH_NTFY=$(sha256sum ntfy.yaml | cut -c1-8)
export HASH_PROMETHEUS=$(sha256sum prometheus.yaml | cut -c1-8)
export HASH_PROMTAIL=$(sha256sum promtail.yaml | cut -c1-8)

tar --sort=name --mtime='@0' --owner=0 --group=0 --numeric-owner \
    -cf utils.tar -C utils .
export HASH_UTILS=$(sha256sum utils.tar | cut -c1-8)

echo "$DISPATCH_TOKEN" | docker login ghcr.io -u outsideworx --password-stdin

docker compose pull
docker stack deploy -c compose.yaml services --detach=false --resolve-image=always
