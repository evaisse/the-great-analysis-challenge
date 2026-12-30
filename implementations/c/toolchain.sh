#!/usr/bin/env bash
set -euo pipefail
source "$TGAC_HELPERS"

case "${1:-}" in
    fetch) ;;
    packages) tgac_packages gcc=4:14.2.0-1 make=4.4.1-2 libc6-dev ;;
    install) ;;
    *) exit 2 ;;
esac
