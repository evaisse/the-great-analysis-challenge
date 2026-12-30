#!/usr/bin/env bash
# Gleam 1.3.1 (Apache-2.0), source from the upstream release commit.
# Upstream publishes hashes for binary releases only. This source archive
# is pinned to commit 89fe4895da88b2eeb9287fd3478eb579c40650de and reviewed by hash.
# Cargo uses Debian Rust and the crates.io SHA-256 values in upstream Cargo.lock.
set -euo pipefail
source "$TGAC_HELPERS"

commit=89fe4895da88b2eeb9287fd3478eb579c40650de
sha256=83ae56cee383d31b0028c938f1217337ca783d5c66e99ed16b87109b46ca8c9f
otp_version=1:27.3.4.1+dfsg-1+deb13u4

locked_crates() {
    tar -xOf "$TGAC_SOURCES/gleam.tar.gz" "gleam-$commit/Cargo.lock" |
        python3 -c '
import sys
import tomllib

for package in tomllib.loads(sys.stdin.read())["package"]:
    if "source" not in package:
        continue
    if package["source"] != "registry+https://github.com/rust-lang/crates.io-index":
        sys.exit("Unexpected Cargo source: " + package["source"])
    print(package["name"], package["version"], package["checksum"])
'
}

case "$1" in
    fetch)
        tgac_fetch "https://codeload.github.com/gleam-lang/gleam/tar.gz/$commit" "$sha256" gleam.tar.gz
        crates=$(locked_crates)
        export -f tgac_fetch tgac_verify
        printf '%s\n' "$crates" | xargs -P 6 -n 3 bash -c '
            tgac_fetch "https://static.crates.io/crates/$1/$1-$2.crate" "$3" "$1-$2.crate"
        ' _
        ;;
    packages)
        tgac_packages gcc=4:14.2.0-1 libc6-dev python3=3.13.5-1 cargo=1.85.1+dfsg1-1+deb13u1 \
            pkg-config=1.8.1-4 libssl-dev=3.5.10-1~deb13u1 \
            erlang-base="$otp_version" erlang-crypto="$otp_version" \
            erlang-eunit="$otp_version" erlang-parsetools="$otp_version"
        ;;
    install)
        tgac_verify "$sha256" gleam.tar.gz
        work=$(mktemp -d)
        trap 'rm -rf "$work"' EXIT
        tar -xf "$TGAC_SOURCES/gleam.tar.gz" -C "$work" --strip-components=1
        mkdir -p "$work/vendor" "$work/.cargo"
        crates=$(locked_crates)
        while read -r name version checksum; do
            package="$name-$version"
            tgac_verify "$checksum" "$package.crate"
            tar -xf "$TGAC_SOURCES/$package.crate" -C "$work/vendor"
            printf '{"files":{},"package":"%s"}\n' "$checksum" > "$work/vendor/$package/.cargo-checksum.json"
        done <<< "$crates"
        cat > "$work/.cargo/config.toml" <<'CARGO'
[source.crates-io]
replace-with = "vendored-sources"

[source.vendored-sources]
directory = "vendor"
CARGO
        cd "$work"
        cargo build --release --locked --offline --package gleam
        install -D target/release/gleam "$TGAC_PREFIX/bin/gleam"
        cat > "$TGAC_PREFIX/prepare.sh" <<'PREPARE'
#!/usr/bin/env bash
set -euo pipefail
chmod +x run.sh
PREPARE
        test "$("$TGAC_PREFIX/bin/gleam" --version)" = "gleam 1.3.1"
        ;;
    *) exit 2 ;;
esac
