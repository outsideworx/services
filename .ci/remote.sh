run_remote() {
    local host="$1"
    shift
    scp -r "$SCRIPT_NAME" .ci "$host:~/"
    ssh "$host" "cd ~ && ./$SCRIPT_NAME $(printf '%q ' "$@")"
}
