#!/usr/bin/env bash
set -euo pipefail
source "$TGAC_HELPERS"

case "${1:-}" in
    fetch) ;;
    packages) tgac_packages lua5.4=5.4.7-1+b2 ;;
    install) ;;
    *) exit 2 ;;
esac
