#!/usr/bin/env bash
# MIT Julia source and bundled dependencies. The release API publishes the
# digest for the full source asset, which supplies the offline build inputs.
set -euo pipefail
source "$TGAC_HELPERS"

version=1.11.9
archive="julia-$version-full.tar.gz"
sha256=497e6321f25fc5041f3f63f9b021ad825167f86665388c87827437aabafc1922

case "${1-}" in
    fetch)
        tgac_fetch "https://github.com/JuliaLang/julia/releases/download/v$version/$archive" "$sha256" "$archive"
        ;;
    packages)
        tgac_packages make bzip2 cmake g++ gfortran libatomic1 m4 patch perl pkgconf python3
        ;;
    install)
        tgac_verify "$sha256" "$archive"
        work=$(mktemp -d /var/tmp/tgac-julia.XXXXXX)
        trap 'rm -rf "$work"' EXIT
        tar -xzf "$TGAC_SOURCES/$archive" -C "$work" --strip-components=1
        cd "$work"
        # Disable BinaryBuilder artifacts and use portable native CPU defaults.
        printf '%s\n' USE_BINARYBUILDER=0 JULIA_CPU_TARGET=generic "prefix=$TGAC_PREFIX" > Make.user
        make -j "${TGAC_JOBS:-2}"
        make install
        ln -s "$TGAC_PREFIX" /usr/local/julia
        "$TGAC_PREFIX/bin/julia" --version
        ;;
    *) exit 2 ;;
esac
