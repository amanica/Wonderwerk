#!/usr/bin/env bash
# Runs the fast tests. They need no window; see docs/src/30-testing.md.
set -euo pipefail

cd "$(dirname "$0")/.."
read -ra julia <<< "${JULIA:-julia +1.13}"
# Remembers a failure, so that bin/hooks/pre-commit can refuse to commit until the tests pass.
failed=""
if git rev-parse --git-dir > /dev/null 2>&1; then
    failed="$(git rev-parse --git-dir)/tests-failed"
    [ -n "$(git config core.hooksPath)" ] || git config core.hooksPath bin/hooks
fi
"${julia[@]}" --startup-file=no --project=test -e 'using Pkg; Pkg.instantiate(; io=devnull)'
status=0
"${julia[@]}" --startup-file=no --project=test test/runtests.jl || status=$?
if [ -n "$failed" ]; then
    if [ "$status" -eq 0 ]; then rm -f "$failed"; else touch "$failed"; fi
fi
exit "$status"
