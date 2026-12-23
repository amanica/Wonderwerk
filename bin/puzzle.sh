#!/usr/bin/env bash
# Checks, traces or sweeps a puzzle file without a window; run it without arguments for how.
set -euo pipefail

cd "$(dirname "$0")/.."
read -ra julia <<< "${JULIA:-julia +1.13}"
exec "${julia[@]}" --startup-file=no --project bin/puzzle.jl "$@"
