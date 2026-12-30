#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
unset DOCKER_DEFAULT_PLATFORM

case "$(docker info --format '{{.Architecture}}')" in
    x86_64|amd64) export TGAC_ARCH=amd64 ;;
    aarch64|arm64) export TGAC_ARCH=arm64 ;;
    *) echo "Unsupported daemon architecture" >&2; exit 1 ;;
esac

recipes=()
if [[ ${1:-} == "" ]]; then set --; fi
if [[ $# == 0 ]]; then
    for implementation in implementations/*/Dockerfile; do
        directory=${implementation%/Dockerfile}
        recipes+=("${directory##*/}")
    done
else
    recipes=("$@")
fi

for language in "${recipes[@]}"; do
    if [[ ! $language =~ ^[a-z][a-z0-9]*$ || ! -f implementations/$language/toolchain.sh ]]; then
        echo "Missing toolchain recipe for $language" >&2
        exit 1
    fi
done

staging=$(mktemp -d "$PWD/toolchains/.build.XXXXXX")
trap 'rm -rf "$staging"' EXIT
export TGAC_HELPERS="$PWD/toolchains/helpers.sh"
mkdir "$staging/recipes" "$staging/sources"
printf '%s\n' "${recipes[@]}" > "$staging/languages"
cache="${TGAC_DOWNLOAD_CACHE:-$PWD/toolchains/.downloads}/$TGAC_ARCH"
for language in "${recipes[@]}"; do
    export TGAC_RECIPE_DIR="$PWD/implementations/$language"
    export TGAC_PREFIX="/opt/tgac/$language"
    export TGAC_SOURCES="$cache/$language"
    mkdir -p "$TGAC_SOURCES"
    bash "$TGAC_RECIPE_DIR/toolchain.sh" fetch
    cp "$TGAC_RECIPE_DIR/toolchain.sh" "$staging/recipes/$language.sh"
    cp -a "$TGAC_SOURCES" "$staging/sources/$language"
done

base=$(sed -n 's/^BASE=//p' toolchains/manifest.md)
cp toolchains/{Dockerfile.full,install.sh,helpers.sh,packages.sh} "$staging/"
if [[ -f toolchains/npm-lock.py ]]; then cp toolchains/npm-lock.py "$staging/"; fi
docker build --build-arg "BASE=$base" --file "$staging/Dockerfile.full" \
    --label "org.chess.toolchains=${recipes[*]}" \
    --tag "${TGAC_IMAGE:-tgac-common:all}" "$staging"
