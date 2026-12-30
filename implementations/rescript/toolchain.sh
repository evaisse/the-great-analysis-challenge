#!/usr/bin/env bash
# ReScript 11.1.4 (MIT), locked with @rescript/core. The npm package
# includes the native OCaml compiler artifacts for amd64/arm64.
set -euo pipefail
source "$TGAC_HELPERS"

case "$1" in
    fetch)
        python3 "$(dirname "$TGAC_HELPERS")/npm-lock.py" fetch
        ;;
    packages)
        tgac_packages python3=3.13.5-1
        tgac_packages nodejs=20.19.2+dfsg-1+deb13u3 npm=9.2.0~ds1-3
        ;;
    install)
        python3 "$(dirname "$TGAC_HELPERS")/npm-lock.py" install
        mkdir -p "$TGAC_PREFIX/bin"
        ln -sfn ../node_modules/.bin/rescript "$TGAC_PREFIX/bin/rescript"
        test "$("$TGAC_PREFIX/bin/rescript" -version)" = 11.1.4
        cat > "$TGAC_PREFIX/prepare.sh" <<'PREPARE'
#!/usr/bin/env bash
# ReScript 11.1.4 (MIT), locked with @rescript/core. The npm package
# includes the native OCaml compiler artifacts for amd64/arm64.
set -euo pipefail
prefix=$(dirname "$(readlink -f "$0")")
cmp "$prefix/package-lock.json" package-lock.json
cp -a "$prefix/node_modules" .
PREPARE
        ;;
    *) exit 2 ;;
esac
