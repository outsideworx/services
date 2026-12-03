# <NAME>:<file> exports HASH_<NAME>, used as the Swarm config name suffix in compose.yaml
CONFIGS=(
    GRAFANA:grafana.ini
    LOGO:logo.png
    LOKI:loki.yaml
    NTFY:ntfy.yaml
    PROMETHEUS:prometheus.yaml
    PROMTAIL:promtail.yaml
)

hash_configs() {
    local entry
    for entry in "${CONFIGS[@]}"; do
        export "HASH_${entry%%:*}=$(hash_file "${entry#*:}")"
    done
    tar --sort=name --mtime='@0' --owner=0 --group=0 --numeric-owner \
        -cf utils.tar -C utils .
    HASH_UTILS=$(hash_file utils.tar)
    export HASH_UTILS
}
