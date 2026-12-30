#!/usr/bin/env bash
set -euo pipefail
source "$TGAC_HELPERS"

case "${1:-}" in
    fetch) ;;
    packages) tgac_packages ghc=9.6.6-4 ;;
    install) ;;
    *) exit 2 ;;
esac
