#!/usr/bin/env bash
# Makes docs/src/assets/screenshot.png, the picture in the README, again, when it changed. Needs a screen.
set -euo pipefail

cd "$(dirname "$0")/.."
read -ra julia <<< "${JULIA:-julia +1.13}"
"${julia[@]}" --startup-file=no --project=docs docs/screenshot.jl
