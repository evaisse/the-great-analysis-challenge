#!/usr/bin/env bash
# Dart 3.12.2, BSD-3-Clause. Exception for the official binary SDK:
# the source build needs a Dart seed and a separately pinned DEPS tree.
# The SDK is hosted by Dart, not a third-party binary or installer.
set -euo pipefail
source "${TGAC_HELPERS:?}"

case "$TGAC_ARCH" in
    amd64) arch=x64; sha=28e47b44cf075f36771046c068bb0d174201cf9c7608744aed1cc23204299c2d ;;
    arm64) arch=arm64; sha=f82c83ece7d168047550dfd4a664e4071ac7c488bddb72dc43102c22d7e0b518 ;;
    *) exit 2 ;;
esac
archive=dartsdk-linux-$arch-release.zip
case "${1:-}" in
    fetch)
        tgac_fetch "https://storage.googleapis.com/dart-archive/channels/stable/release/3.12.2/sdk/$archive" "$sha" "$archive"
        ;;
    packages)
        tgac_packages unzip=6.0-29+deb13u1 libstdc++6
        ;;
    install)
        tgac_verify "$sha" "$archive"
        work=$(mktemp -d)
        trap 'rm -rf "$work"' EXIT
        unzip -q "$TGAC_SOURCES/$archive" -d "$work"
        mkdir -p "$TGAC_PREFIX"
        cp -a "$work/dart-sdk/." "$TGAC_PREFIX/"
        "$TGAC_PREFIX/bin/dart" --version
        ;;
    *) exit 2 ;;
esac
