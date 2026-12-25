CONFIGS=(
    GRAFANA:grafana.ini
    LOGO:logo.png
    LOKI:loki.yaml
    NTFY:ntfy.yaml
    PROMETHEUS:prometheus.yaml
    PROMTAIL:promtail.yaml
)

hash_configs() {
    local entry hash
    for entry in "${CONFIGS[@]}"; do
        hash=$(hash_file "${entry#*:}")
        export "HASH_${entry%%:*}=$hash"
    done
    tar --sort=name --mtime='@0' --owner=0 --group=0 --numeric-owner \
        -cf utils.tar -C utils .
    HASH_UTILS=$(hash_file utils.tar)
    export HASH_UTILS
}
