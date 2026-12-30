#!/usr/bin/env bash
# Elixir 1.17.3 (Apache-2.0), source from the upstream release commit.
# Upstream has precompiled checksums only. Review commit 78f63d08313677a680868685701ae79a2459dcc1 before refreshing this archive hash.
set -euo pipefail
source "$TGAC_HELPERS"

commit=78f63d08313677a680868685701ae79a2459dcc1
sha256=a3e588a238f497c7cf42dda3fd49b64aba254b42bc0cfab1f38385442a12ebf4
otp_version=1:27.3.4.1+dfsg-1+deb13u4

case "$1" in
    fetch)
        tgac_fetch "https://codeload.github.com/elixir-lang/elixir/tar.gz/$commit" "$sha256" elixir.tar.gz
        ;;
    packages)
        tgac_packages make erlang-base="$otp_version" erlang-dev="$otp_version" \
            erlang-parsetools="$otp_version" erlang-crypto="$otp_version" \
            erlang-inets="$otp_version" erlang-ssl="$otp_version" \
            erlang-tools="$otp_version" erlang-runtime-tools="$otp_version" \
            erlang-public-key="$otp_version"
        ;;
    install)
        tgac_verify "$sha256" elixir.tar.gz
        work=$(mktemp -d)
        trap 'rm -rf "$work"' EXIT
        tar -xf "$TGAC_SOURCES/elixir.tar.gz" -C "$work" --strip-components=1
        make -C "$work" install PREFIX="$TGAC_PREFIX"
        "$TGAC_PREFIX/bin/elixir" --version | grep -F 'Elixir 1.17.3 '
        ;;
    *) exit 2 ;;
esac
