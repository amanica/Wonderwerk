#!/usr/bin/env bash
# Plays the game from this checkout. On main it first fetches the newest version, if there is one.
# Set WONDERWERK_UPDATE=no to skip that. Arguments go to the game; see README.md.
set -euo pipefail

cd "$(dirname "$0")/.."

# Never stops the game from starting, and never touches local changes or commits.
update() {
    [ "${WONDERWERK_UPDATE:-yes}" != no ] || return 0
    [ "$(git symbolic-ref --quiet --short HEAD 2> /dev/null)" = main ] || return 0
    git rev-parse --quiet --verify '@{upstream}' > /dev/null 2>&1 || return 0
    # Without questions about passwords, and without waiting long when there is no network.
    if ! GIT_TERMINAL_PROMPT=0 GIT_SSH_COMMAND="${GIT_SSH_COMMAND:-ssh -o BatchMode=yes}" \
        timeout 15 git fetch --quiet 2> /dev/null; then
        echo "Could not look for a newer version; playing this one."
        return 0
    fi
    [ "$(git rev-list --count 'HEAD..@{upstream}')" -gt 0 ] || return 0
    if git merge --ff-only --quiet '@{upstream}' > /dev/null 2>&1; then
        echo "Updated to the newest version."
    else
        echo "There is a newer version, but local changes are in the way; playing this one."
    fi
}

# In one block, so that an update of this file itself does no harm.
{
    update
    read -ra julia <<< "${JULIA:-julia +1.13}"
    WONDERWERK_VERSION=$(packaging/version.sh)
    export WONDERWERK_VERSION
    "${julia[@]}" --startup-file=no --project -e 'using Pkg; Pkg.instantiate(; io=devnull)'
    exec packaging/on-any-card.sh "${julia[@]}" --startup-file=no --project -m Wonderwerk "$@"
}
