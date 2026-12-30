#!/usr/bin/env bash
# TypeScript 5.9.2 (Apache-2.0) from the npm lock. The shared JavaScript
# recipe installs Bun 1.2.22, which runs the compiler and test commands.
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
        ln -sfn ../../javascript/bin/bun "$TGAC_PREFIX/bin/bun"
        ln -sfn ../node_modules/.bin/tsc "$TGAC_PREFIX/bin/tsc"
        test "$("$TGAC_PREFIX/bin/tsc" --version)" = "Version 5.9.2"
        cat > "$TGAC_PREFIX/prepare.sh" <<'PREPARE'
#!/usr/bin/env bash
# TypeScript 5.9.2 (Apache-2.0) from the npm lock. The shared JavaScript
# recipe installs Bun 1.2.22, which runs the compiler and test commands.
set -euo pipefail
prefix=$(dirname "$(readlink -f "$0")")
cmp "$prefix/package-lock.json" package-lock.json
cp -a "$prefix/node_modules" .
PREPARE
        ;;
    *) exit 2 ;;
esac
