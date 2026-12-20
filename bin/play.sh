#!/usr/bin/env bash
# Plays the game from this checkout. Arguments go to the game; see README.md.
set -euo pipefail

cd "$(dirname "$0")/.."
read -ra julia <<< "${JULIA:-julia +1.13}"
"${julia[@]}" --startup-file=no --project -e 'using Pkg; Pkg.instantiate(; io=devnull)'
exec "${julia[@]}" --startup-file=no --project -m Wonderwerk "$@"
