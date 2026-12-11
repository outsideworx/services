#!/bin/bash

SCRIPT_NAME=$(basename "$0")

set -e

cd "$(dirname "$0")"
for script in .ci/*.sh; do
    source "$script"
done

for arg in "${@:2}"; do
    if [ "$arg" == "--host" ]; then
        fail "--host must be the first parameter"
    fi
done

if [ "$1" == "--host" ]; then
    if [ -z "$2" ]; then
        fail "--host requires a target (e.g. user@server)"
    fi
    # Only --network is self-contained: --secrets must run on the Swarm manager
    # it targets, and the deployment needs the repo's config files and .env.
    if [ "$3" != "--network" ]; then
        fail "--host only supports --network (e.g. --host user@server --network <IP>)"
    fi
    run_remote "$2" "${@:3}"
    exit 0
fi

if [ "$1" == "--network" ]; then
    if [ -n "$3" ]; then
        fail "Unknown parameter: '$3'"
    fi
    setup_network "$2"
    exit 0
fi

if [ "$1" == "--secrets" ]; then
    set -a; source .env; set +a
    trap 'rm -f authelia.yaml authelia-users.yaml' EXIT
    create_secrets
    exit 0
fi

if [ -n "$1" ]; then
    fail "Unknown parameter: '$1'"
fi

set -a; source .env; set +a

trap 'rm -f utils.tar' EXIT
check_authelia_secrets
hash_configs
deploy_stack
