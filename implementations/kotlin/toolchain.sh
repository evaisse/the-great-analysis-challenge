#!/usr/bin/env bash
# Apache-2.0. Release SHA-256 from the adjacent upstream .zip.sha256 asset.
# JetBrains' prebuilt JVM compiler is a bootstrap exception. It avoids fetching
# the historical Gradle/compiler/plugin graph during the build. The same ZIP
# runs on either native architecture with the signed Debian JDK.
set -euo pipefail
source "$TGAC_HELPERS"

version=1.9.10
archive="kotlin-compiler-$version.zip"
sha256=7d74863deecf8e0f28ea54c3735feab003d0eac67e8d3a791254b16889c2034224

case "${1-}" in
    fetch)
        tgac_fetch "https://github.com/JetBrains/kotlin/releases/download/v$version/$archive" "$sha256" "$archive"
        ;;
    packages)
        tgac_packages openjdk-21-jdk-headless unzip
        ;;
    install)
        tgac_verify "$sha256" "$archive"
        work=$(mktemp -d)
        trap 'rm -rf "$work"' EXIT
        unzip -q "$TGAC_SOURCES/$archive" -d "$work"
        mkdir -p "$TGAC_PREFIX"
        cp -a "$work/kotlinc/." "$TGAC_PREFIX/"
        printf "%s\n" "mkdir -p build/libs" > "$TGAC_PREFIX/prepare.sh"
        "$TGAC_PREFIX/bin/kotlinc" -version
        ;;
    *) exit 2 ;;
esac
