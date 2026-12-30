#!/usr/bin/env bash
# Called by recipes on the host (fetch) and in Docker (install).
tgac_verify() {
    local digest=$1 filename=$2
    [[ $digest =~ ^[0-9a-f]{64}$ && $filename != */* && $filename != "." && $filename != ".." ]] || return 2
    (cd "$TGAC_SOURCES" && printf '%s  %s\n' "$digest" "$filename" | sha256sum --strict -c -)
}

tgac_fetch() {
    local url=$1 digest=$2 filename=$3 temporary
    [[ $url == https://* && $digest =~ ^[0-9a-f]{64}$ && $filename != */* && $filename != "." && $filename != ".." ]] || return 2
    if [[ -f $TGAC_SOURCES/$filename ]]; then
        tgac_verify "$digest" "$filename"
        return
    fi
    temporary=$(mktemp "$TGAC_SOURCES/.download.XXXXXX")
    if ! curl --fail --silent --show-error --location --proto '=https' --proto-redir '=https' "$url" -o "$temporary" ||
        ! tgac_verify "$digest" "${temporary##*/}"; then
        rm -f -- "$temporary"
        return 1
    fi
    mv -- "$temporary" "$TGAC_SOURCES/$filename"
}

tgac_apt() {
    apt-get update -qq &&
        DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends "$@" &&
        rm -rf /var/lib/apt/lists/*
}

# A recipe declares one package argument per line. Only the APT layer installs.
tgac_packages() {
    printf '%s\n' "$@"
}
