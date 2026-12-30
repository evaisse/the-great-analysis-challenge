#!/usr/bin/env bash
set -euo pipefail
export TGAC_ARCH
TGAC_ARCH=$(dpkg --print-architecture)
export TGAC_HELPERS=/opt/tgac/inputs/helpers.sh

while IFS= read -r language; do
    export TGAC_SOURCES="/opt/tgac/inputs/sources/$language"
    export TGAC_PREFIX="/opt/tgac/$language"
    mkdir -p "$TGAC_PREFIX"
    echo "== Install $language ($TGAC_ARCH) =="
    bash "/opt/tgac/inputs/recipes/$language.sh" install
done < /opt/tgac/inputs/languages
cp /opt/tgac/inputs/languages /opt/tgac/languages
cp -r /opt/tgac/inputs/recipes /opt/tgac/recipes
dpkg-query -W > /opt/tgac/packages
