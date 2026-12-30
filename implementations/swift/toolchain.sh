#!/usr/bin/env bash
# Swift 6.0.3 (Apache-2.0 with runtime library exception). Use the official
# Swift SDK as an explicit exception. Swift compilation is self-hosting and
# requires a Swift seed and a matched set of LLVM, Clang and Swift repositories.
set -euo pipefail
source "${TGAC_HELPERS:?}"

case "$TGAC_ARCH" in
    amd64) distro=ubuntu2404; platform=ubuntu24.04 ;;
    arm64) distro=ubuntu2404-aarch64; platform=ubuntu24.04-aarch64 ;;
    *) exit 2 ;;
esac
archive=swift-6.0.3-RELEASE-$platform.tar.gz
url=https://download.swift.org/swift-6.0.3-release/$distro/swift-6.0.3-RELEASE/$archive
signer=52BB7E3DE28A71BE22EC05FFEF80A866B47A981F

verify_release() {
    local keys_dir
    keys_dir=$1
    chmod 700 "$keys_dir"
    gpg --batch --homedir "$keys_dir" --import "$TGAC_SOURCES/swift-keys.asc"
    gpg --batch --homedir "$keys_dir" --export "$signer" > "$keys_dir/trusted.gpg"
    test -s "$keys_dir/trusted.gpg"
    gpgv --keyring "$keys_dir/trusted.gpg" "$TGAC_SOURCES/$archive.sig" "$TGAC_SOURCES/$archive"
}

case "${1:-}" in
    fetch)
        work=$(mktemp -d)
        trap 'rm -rf "$work"' EXIT
        mkdir "$work/keys"
        # The detached signature is checked against the pinned Swift 6.x
        # release signing fingerprint, including on every cached build.
        for file in "$archive" "$archive.sig" swift-keys.asc; do
            if [[ ! -f "$TGAC_SOURCES/$file" ]]; then
                current_url=$url
                case "$file" in
                    *.sig) current_url=$url.sig ;;
                    *.asc) current_url=https://www.swift.org/keys/all-keys.asc ;;
                esac
                curl -fLsS --proto '=https' --proto-redir '=https' "$current_url" -o "$work/$file"
                mv "$work/$file" "$TGAC_SOURCES/$file"
            fi
        done
        verify_release "$work/keys"
        ;;
    packages)
        tgac_packages gnupg gpgv gcc libc6-dev libcurl4t64 libedit2 libncurses6 \
            libsqlite3-0 libxml2 libzstd1 zlib1g
        ;;
    install)
        work=$(mktemp -d)
        trap 'rm -rf "$work"' EXIT
        mkdir "$work/keys"
        verify_release "$work/keys"
        mkdir -p "$TGAC_PREFIX"
        tar -xzf "$TGAC_SOURCES/$archive" -C "$TGAC_PREFIX" --strip-components=2 \
            "swift-6.0.3-RELEASE-$platform/usr"
        "$TGAC_PREFIX/bin/swift" --version
        ;;
    *) exit 2 ;;
esac
