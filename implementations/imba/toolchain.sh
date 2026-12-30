#!/usr/bin/env bash
# Imba 2.0.0 alpha (MIT) from the npm lock. Its locked esbuild package
# includes platform binaries. The engine executes on signed Debian Node 20.
set -euo pipefail
source "$TGAC_HELPERS"

case "$1" in
    fetch)
        python3 "$(dirname "$TGAC_HELPERS")/npm-lock.py" fetch
        ;;
    packages)
        tgac_packages python3=3.13.5-1
        tgac_packages nodejs=20.19.2+dfsg-1+deb13u3
        ;;
    install)
        python3 "$(dirname "$TGAC_HELPERS")/npm-lock.py" install
        mkdir -p "$TGAC_PREFIX/bin"
        ln -sfn ../node_modules/.bin/imba "$TGAC_PREFIX/bin/imba"
        test "$("$TGAC_PREFIX/bin/imba" --version)" = 2.0.0-alpha.247
        cat > "$TGAC_PREFIX/prepare.sh" <<'PREPARE'
#!/usr/bin/env bash
# Imba 2.0.0 alpha (MIT) from the npm lock. Its locked esbuild package
# includes platform binaries. The engine executes on signed Debian Node 20.
set -euo pipefail
prefix=$(dirname "$(readlink -f "$0")")
cmp "$prefix/package-lock.json" package-lock.json
cp -a "$prefix/node_modules" .
PREPARE
        ;;
    *) exit 2 ;;
esac
