#!/usr/bin/env bash
# Nim 2.0.16, MIT. The release includes the generated C bootstrap for Linux.
set -euo pipefail
source "${TGAC_HELPERS:?}"

archive=nim-2.0.16.tar.xz
sha=b2e70c6c011b5507093090a8887fa252773208fd047ee38f8562e2569e5c378a
case "${1:-}" in
    fetch)
        tgac_fetch "https://nim-lang.org/download/$archive" "$sha" "$archive"
        ;;
    packages)
        tgac_packages gcc libc6-dev xz-utils
        ;;
    install)
        tgac_verify "$sha" "$archive"
        work=$(mktemp -d)
        trap 'rm -rf "$work"' EXIT
        tar -xJf "$TGAC_SOURCES/$archive" -C "$work" --strip-components=1
        cd "$work"
        sh build.sh
        mkdir -p "$TGAC_PREFIX/bin"
        install -m755 bin/nim "$TGAC_PREFIX/bin/"
        cp -a lib config copying.txt "$TGAC_PREFIX/"
        "$TGAC_PREFIX/bin/nim" --version
        ;;
    *) exit 2 ;;
esac
