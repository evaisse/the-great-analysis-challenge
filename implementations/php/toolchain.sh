#!/usr/bin/env bash
# PHP-3.01 source, official release checksums at https://www.php.net/releases/index.php?json&version=8.3.38
set -euo pipefail
source "$TGAC_HELPERS"

version=8.3.38
archive="php-$version.tar.xz"
sha256=c66ae4a604629c44af9a702a60961053cbc989c3b1796c5d8f525a5a8f0ea415

case "${1-}" in
    fetch)
        tgac_fetch "https://www.php.net/distributions/$archive" "$sha256" "$archive"
        ;;
    packages)
        tgac_packages gcc make libc6-dev bison pkgconf re2c xz-utils
        ;;
    install)
        tgac_verify "$sha256" "$archive"
        work=$(mktemp -d)
        trap 'rm -rf "$work"' EXIT
        tar -xJf "$TGAC_SOURCES/$archive" -C "$work" --strip-components=1
        cd "$work"
        # CLI, core extensions and PCRE/JSON are enough for the engine.
        ./configure --prefix="$TGAC_PREFIX" --disable-all --enable-cli --disable-cgi --disable-phpdbg --enable-ctype --without-pear
        make -j "${TGAC_JOBS:-2}"
        make install
        "$TGAC_PREFIX/bin/php" -v
        ;;
    *) exit 2 ;;
esac
