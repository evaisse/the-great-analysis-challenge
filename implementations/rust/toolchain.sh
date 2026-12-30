#!/usr/bin/env bash
# Rust and Cargo 1.85.1 from signed Debian trixie (MIT OR Apache-2.0).
# Explicit compatibility update from legacy Dockerfile rust:1.84-slim.
# The engine targets edition 2021 and Cargo.toml has no dependencies.
set -euo pipefail
source "${TGAC_HELPERS:?}"

version=1.85.1+dfsg1-1+deb13u1
case "${1:-}" in
    fetch) ;;
    packages)
        tgac_packages "rustc=$version" "cargo=$version" gcc libc6-dev
        ;;
    install)
        mkdir -p "$TGAC_PREFIX/bin"
        ln -sfn /usr/bin/rustc "$TGAC_PREFIX/bin/rustc"
        ln -sfn /usr/bin/cargo "$TGAC_PREFIX/bin/cargo"
        "$TGAC_PREFIX/bin/rustc" --version
        "$TGAC_PREFIX/bin/cargo" --version
        ;;
    *) exit 2 ;;
esac
