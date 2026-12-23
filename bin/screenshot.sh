#!/usr/bin/env bash
# Makes docs/src/assets/screenshot.png, the picture in the README, again. Needs a screen to draw on.
set -euo pipefail

cd "$(dirname "$0")/.."
read -ra julia <<< "${JULIA:-julia +1.13}"
"${julia[@]}" --startup-file=no --project=docs docs/screenshot.jl
echo "Made docs/src/assets/screenshot.png"
