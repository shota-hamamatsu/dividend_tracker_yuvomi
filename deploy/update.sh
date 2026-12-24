#!/bin/sh
# Updates the sidecar and the module to the latest main.
# Run it in the folder with docker-compose.yml (see docs/specs/update-script.md):
#   sudo sh dividend_tracker_yuvomi/deploy/update.sh
set -eu

ARCHIVE=https://github.com/shota-hamamatsu/dividend_tracker_yuvomi/archive/refs/heads/main.tar.gz

fail() {
    echo "Error: $1" >&2
    exit 1
}

# git pull for a git clone, otherwise (no git, or a copied folder) the archive from GitHub
download() {
    if [ -d "$repo/.git" ] && command -v git > /dev/null; then
        git -C "$repo" pull --ff-only
        return
    fi
    tmp=$(mktemp -d)
    trap 'rm -rf "$tmp"' EXIT
    # Download and unpack completely before touching the folder in use
    curl -fsSL -o "$tmp/main.tar.gz" "$ARCHIVE"
    mkdir "$tmp/new"
    tar -xzf "$tmp/main.tar.gz" -C "$tmp/new" --strip-components=1
    cp -r "$tmp/new/." "$repo/"
}

# In a function, so that the whole script is read before the update replaces this file
main() {
    repo=$(cd "$(dirname "$0")/.." && pwd)
    module=modules/dividend-tracker
    data=dividend-data

    # Check everything first, before changing anything
    [ -d "$data" ] || fail "$data not found. Run this in the folder with docker-compose.yml."
    [ -d "$module" ] || fail "$module not found. Install the module first."
    docker compose config --services | grep -qx dividend-tracker ||
        fail "docker-compose.yml has no dividend-tracker service."

    if [ -f "$data/records.json" ]; then
        backup="$data/records.json.bak-$(date +%Y%m%d-%H%M%S)"
        cp -p "$data/records.json" "$backup"
        echo "Backup: $backup"
    fi

    download
    cp -r "$repo/$module/." "$module/"
    # --build only matters when the service is built from server/Dockerfile.
    # The restart is for a service that runs the mounted repository directly.
    docker compose up -d --no-deps --build dividend-tracker
    docker compose restart dividend-tracker

    echo "Updated to version $(sed -n 's/^ *"version": "\(.*\)".*/\1/p' "$module/module.json")"
}

main; exit # on one line, so nothing is read from the replaced file
