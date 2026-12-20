#!/usr/bin/env bash
# Runs the fast tests. They need no window; see docs/src/30-testing.md.
set -euo pipefail

cd "$(dirname "$0")/.."
read -ra julia <<< "${JULIA:-julia +1.13}"
"${julia[@]}" --startup-file=no --project=test -e 'using Pkg; Pkg.instantiate(; io=devnull)'
exec "${julia[@]}" --startup-file=no --project=test test/runtests.jl
