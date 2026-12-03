deploy_stack() {
    echo "$DISPATCH_TOKEN" | docker login ghcr.io -u outsideworx --password-stdin
    docker compose pull
    docker stack deploy -c compose.yaml services --detach=false --resolve-image=always
}
