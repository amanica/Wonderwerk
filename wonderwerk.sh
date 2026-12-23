#!/usr/bin/env bash
# Double-click to play on Linux: it updates, gets ready and plays. The first time it also adds
# Wonderwerk to the menu and gives this file the game's icon.
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"

# Started from a file manager there is nowhere to show the first, slow start or a problem: open a terminal.
if [ ! -t 1 ] && [ -z "${WONDERWERK_IN_TERMINAL:-}" ] && command -v x-terminal-emulator > /dev/null; then
    export WONDERWERK_IN_TERMINAL=yes
    exec x-terminal-emulator -e "$here/wonderwerk.sh" "$@"
fi

if ! command -v "${JULIA:-julia}" > /dev/null && [ -z "${JULIA:-}" ]; then
    echo "Wonderwerk needs Julia. Install juliaup from https://github.com/JuliaLang/juliaup and try again."
    read -rp "Press Enter to close." _
    exit 1
fi

# The packaged game may be in the menu already; that one stays.
data="${XDG_DATA_HOME:-$HOME/.local/share}"
[ -e "$data/applications/wonderwerk.desktop" ] || "$here/bin/install.sh" || true
# Nemo, Nautilus and Caja show this icon in place of a script's.
gio set "$here/wonderwerk.sh" metadata::custom-icon "file://$here/packaging/wonderwerk.svg" 2> /dev/null || true

if ! "$here/bin/play.sh" "$@"; then
    [ -n "${WONDERWERK_IN_TERMINAL:-}" ] && read -rp "Something went wrong. Press Enter to close." _
    exit 1
fi
