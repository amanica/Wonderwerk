#!/usr/bin/env bash
# Puts the given files on the "latest" release, in place of the ones from before. For the workflows.
set -euo pipefail

notes="Built from the newest commit on main. The game shows which one on its main screen."
# Both workflows may get here at once; only one of them makes the release.
gh release view latest > /dev/null 2>&1 ||
    gh release create latest --prerelease --title "Newest build" --notes "$notes" ||
    gh release view latest > /dev/null
git push --force origin "HEAD:refs/tags/latest"
gh release upload latest "$@" --clobber
