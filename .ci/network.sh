NETWORKS=(edge outsideworx)

WG_EASY_MODULES=(ip_tables iptable_nat ip6_tables ip6table_nat)

setup_network() {
    local network
    if [ -n "$1" ]; then
        docker swarm init --advertise-addr "$1"
    else
        echo "Warning: no IP address provided, skipping swarm init"
    fi
    for network in "${NETWORKS[@]}"; do
        if ! docker network inspect "$network" > /dev/null 2>&1; then
            docker network create -d overlay --attachable "$network"
        fi
    done
    printf '%s\n' "${WG_EASY_MODULES[@]}" > /etc/modules-load.d/wg-easy.conf
    systemctl restart systemd-modules-load.service
}
