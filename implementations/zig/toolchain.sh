#!/usr/bin/env bash
# Zig 0.16.0, MIT. The official bootstrap release bundles LLVM, Clang,
# LLD, zlib and zstd sources and needs no previous Zig binary.
set -euo pipefail
source "${TGAC_HELPERS:?}"

archive=zig-bootstrap-0.16.0.tar.xz
sha=2a8266a4205772ef40838c8cbdf14875855a515ff3adf89b49c2d2ae93613d10
case "${1:-}" in
    fetch)
        tgac_fetch "https://ziglang.org/download/0.16.0/$archive" "$sha" "$archive"
        ;;
    packages)
        case "$TGAC_ARCH" in
            amd64) ninja=1.12.1-1 ;;
            arm64) ninja=1.12.1-1+b1 ;;
            *) exit 2 ;;
        esac
        tgac_packages cmake=3.31.6-2 "ninja-build=$ninja" g++ make python3 xz-utils
        ;;
    install)
        tgac_verify "$sha" "$archive"
        work=$(mktemp -d /var/tmp/tgac-zig.XXXXXX)
        trap 'rm -rf "$work"' EXIT
        tar -xJf "$TGAC_SOURCES/$archive" -C "$work" --strip-components=1
        cd "$work"
        case "$TGAC_ARCH" in
            amd64) target=x86_64-linux-musl ;;
            arm64) target=aarch64-linux-musl ;;
            *) exit 2 ;;
        esac
        CMAKE_GENERATOR=Ninja CMAKE_BUILD_PARALLEL_LEVEL="${TGAC_JOBS:-2}" \
            ./build "$target" baseline
        mkdir -p "$TGAC_PREFIX/bin"
        cp -a "out/zig-$target-baseline/." "$TGAC_PREFIX/"
        ln -sfn ../zig "$TGAC_PREFIX/bin/zig"
        "$TGAC_PREFIX/bin/zig" version
        ;;
    *) exit 2 ;;
esac
