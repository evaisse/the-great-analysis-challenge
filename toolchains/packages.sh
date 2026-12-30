#!/usr/bin/env bash
set -euo pipefail

export TGAC_ARCH TGAC_HELPERS=/opt/tgac/inputs/helpers.sh
TGAC_ARCH=$(dpkg --print-architecture)
source "$TGAC_HELPERS"

declare -A packages=()
while IFS= read -r language; do
    declared=$(bash "/opt/tgac/inputs/recipes/$language.sh" packages)
    while IFS= read -r package; do
        [[ -n $package ]] || continue
        if [[ ! $package =~ ^[a-z0-9][a-z0-9.+-]*(=[a-zA-Z0-9.+:~_-]+)?$ ]]; then
            echo "Invalid APT package in the $language recipe: $package" >&2
            exit 1
        fi
        name=${package%%=*}
        if [[ $package == *=* ]]; then
            previous=${packages[$name]:-$name}
            if [[ $previous != "$name" && $previous != "$package" ]]; then
                echo "Conflicting versions of $name: $previous and $package" >&2
                exit 1
            fi
            packages[$name]=$package
        elif [[ -z ${packages[$name]:-} ]]; then
            packages[$name]=$name
        fi
    done <<< "$declared"
done < /opt/tgac/inputs/languages

if (( ${#packages[@]} )); then
    tgac_apt "${packages[@]}"
fi
