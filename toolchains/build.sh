#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
unset DOCKER_DEFAULT_PLATFORM
# Only send build inputs to BuildKit. Documentation edits leave layers reusable.
context=$(mktemp -d ./.build.XXXXXX)
trap 'rm -rf "$context"' EXIT
sed -n '/^```sh$/,/^```$/{ /^```/!p; }' manifest.md > "$context/manifest"
source "$context/manifest"
if [[ ! -f go.tar.gz ]]; then
    curl -fsS --proto '=https' "https://dl.google.com/go/go$GO_VERSION.src.tar.gz" -o "$context/download"
    echo "$GO_SHA256  $context/download" | sha256sum -c -
    mv "$context/download" go.tar.gz
fi
echo "$GO_SHA256  go.tar.gz" | sha256sum -c -
case "$(docker info --format '{{.Architecture}}')" in
    x86_64|amd64|arm64|aarch64) ;;
    *) echo "Unsupported daemon architecture" >&2; exit 1 ;;
esac

cp Dockerfile "$context/"
ln go.tar.gz "$context/go.tar.gz"
docker build --build-arg BASE="$BASE" -t tgac-common:pilot "$context"
