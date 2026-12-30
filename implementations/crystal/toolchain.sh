#!/usr/bin/env bash
# Crystal 1.22.3 (Apache-2.0) supplies Time.instant, missing in Debian's 1.14.
# Self-hosting compiler. Use the same release's pinned upstream bootstrap
# compiler because older distro releases are unsuitable or missing on ARM64.
set -euo pipefail
source "${TGAC_HELPERS:?}"

version=1.22.3
commit=3462c0774d5353a76c5f95cf51cea597ba7b8f29
archive=crystal-$version-src.tar.gz
sha=fed18d4452355e217776a382cc112ea21a6e3fe595783a70d47f2fd030d56bda
case "$TGAC_ARCH" in
    amd64) arch=x86_64; seed_sha=140302ecb6316b6202895caf3a4764810a0d60b0ca2d81c8156891171dc2ff60 ;;
    arm64) arch=aarch64; seed_sha=cb6656dd631517e376a068c4567d59c07a88dc3b41e42d2e03e7c20be290e112 ;;
    *) exit 2 ;;
esac
seed=crystal-$version-1-linux-$arch-bundled.tar.gz
case "${1:-}" in
    fetch)
        tgac_fetch "https://codeload.github.com/crystal-lang/crystal/tar.gz/$commit" "$sha" "$archive"
        tgac_fetch "https://github.com/crystal-lang/crystal/releases/download/$version/$seed" "$seed_sha" "$seed"
        ;;
    packages)
        tgac_packages llvm-19-dev g++ make pkgconf libgc-dev libpcre2-dev \
            libevent-dev libyaml-dev libgmp-dev libssl-dev zlib1g-dev
        ;;
    install)
        tgac_verify "$sha" "$archive"
        tgac_verify "$seed_sha" "$seed"
        work=$(mktemp -d)
        trap 'rm -rf "$work"' EXIT
        mkdir "$work/source" "$work/seed"
        tar -xzf "$TGAC_SOURCES/$archive" -C "$work/source" --strip-components=1
        tar -xzf "$TGAC_SOURCES/$seed" -C "$work/seed" --strip-components=1
        cd "$work/source"
        make crystal install_compiler release=1 threads="${TGAC_JOBS:-2}" \
            CRYSTAL="$work/seed/bin/crystal" LLVM_CONFIG=llvm-config-19 \
            CRYSTAL_CONFIG_BUILD_COMMIT="${commit:0:8}" PREFIX="$TGAC_PREFIX"
        "$TGAC_PREFIX/bin/crystal" --version
        ;;
    *) exit 2 ;;
esac
