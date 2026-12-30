#!/usr/bin/env bash
# Elm 0.19.1 (BSD-3-Clause) and Node 20 (MIT), signed Debian 13 packages.
# Node 20 is a compatibility candidate for the existing Node 22 bridge.
set -euo pipefail
source "$TGAC_HELPERS"

case "$1" in
    fetch) ;;
    packages)
        tgac_packages elm-compiler=0.19.1-4 nodejs=20.19.2+dfsg-1+deb13u3
        ;;
    install)
        mkdir -p "$TGAC_PREFIX/bin"
        ln -sfn /usr/bin/elm "$TGAC_PREFIX/bin/elm"
        ln -sfn /usr/bin/node "$TGAC_PREFIX/bin/node"
        cat > "$TGAC_PREFIX/prepare.sh" <<'PREPARE'
#!/usr/bin/env bash
set -euo pipefail
mkdir -p "$HOME/.elm"
cp -R vendor/elm-home/. "$HOME/.elm/"
PREPARE
        test "$("$TGAC_PREFIX/bin/elm" --version)" = 0.19.1
        ;;
    *) exit 2 ;;
esac
