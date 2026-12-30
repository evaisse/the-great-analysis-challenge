#!/usr/bin/env bash
# Bun 1.2.22 (MIT) from the official @oven npm scope. Binary exception:
# building Bun requires its matching Zig compiler and custom WebKit builds.
# SHA-256 values were computed after checking the registry's SHA-512 SRI.
set -euo pipefail
source "$TGAC_HELPERS"

case "$TGAC_ARCH" in
    amd64) platform=x64; sha256=c0326e3066a7deb2eec52ce67fe7d62a69843b1e7b6d802b2166db0d9ad81e37 ;;
    arm64) platform=aarch64; sha256=79de3a0f55ebaac268cb14b1dfb36c3f7bbe9c78aeaf890c8acee7de8a49cb6d ;;
    *) exit 2 ;;
esac

case "$1" in
    fetch)
        tgac_fetch "https://registry.npmjs.org/@oven/bun-linux-$platform/-/bun-linux-$platform-1.2.22.tgz" "$sha256" bun.tgz
        ;;
    packages)
        ;;
    install)
        tgac_verify "$sha256" bun.tgz
        mkdir -p "$TGAC_PREFIX/bin"
        tar -xzf "$TGAC_SOURCES/bun.tgz" -C "$TGAC_PREFIX" --strip-components=1 package/bin/bun
        test "$("$TGAC_PREFIX/bin/bun" --version)" = 1.2.22
        ;;
    *) exit 2 ;;
esac
