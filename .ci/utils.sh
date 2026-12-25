fail() {
    echo "Error: $1" >&2
    exit 1
}

hash_file() {
    sha256sum "$1" | cut -c1-8
}

hash_template() {
    local template="$1" variable
    shift
    { cat "$template"; for variable in "$@"; do printf '%s' "${!variable}"; done; } | sha256sum | cut -c1-8
}
