#!/usr/bin/env bash
set -euo pipefail
source "$TGAC_HELPERS"

case "${1:-}" in
    fetch) ;;
    packages) tgac_packages python3=3.13.5-1 ;;
    install) ;;
    *) exit 2 ;;
esac
