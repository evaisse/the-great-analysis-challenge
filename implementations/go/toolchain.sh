#!/usr/bin/env bash
set -euo pipefail
source "$TGAC_HELPERS"

# Source SHA-256 from https://go.dev/dl/?mode=json&include=all
version=1.23.12
digest=e1cce9379a24e895714a412c7ddd157d2614d9edbe83a84449b6e1840b4f1226
archive=go${version}.src.tar.gz
case "${1:-}" in
    fetch) tgac_fetch "https://dl.google.com/go/$archive" "$digest" "$archive" ;;
    packages)
        tgac_packages gcc libc6-dev golang-go=2:1.24~2
        ;;
    install)
        tgac_verify "$digest" "$archive"
        mkdir -p "$TGAC_PREFIX"
        tar --strip-components=1 -C "$TGAC_PREFIX" -xzf "$TGAC_SOURCES/$archive"
        (
            cd "$TGAC_PREFIX/src"
            GOCACHE=/tmp/tgac-go-cache GOROOT_BOOTSTRAP=/usr/lib/go ./make.bash
        )
        "$TGAC_PREFIX/bin/go" version | grep -F " go$version "
        rm -rf /tmp/tgac-go-cache
        ;;
    *) exit 2 ;;
esac
