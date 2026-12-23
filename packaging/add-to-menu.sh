#!/bin/sh
# Adds Wonderwerk to this user's menu, started with the given command. With --can-uninstall the item
# also offers to uninstall, with the command's --uninstall.
set -eu

here=$(dirname "$(readlink -f "$0")")
# Not resolved, so that a link to the current version keeps working after an update.
command="$(cd "$(dirname "$1")" && pwd -L)/$(basename "$1")"
data="${XDG_DATA_HOME:-$HOME/.local/share}"
entry="$data/applications/wonderwerk.desktop"
icon="$data/icons/wonderwerk.svg"

mkdir -p "$data/applications" "$data/icons"
cp "$here/wonderwerk.svg" "$icon"
cat > "$entry" << ENTRY
[Desktop Entry]
Type=Application
Name=Wonderwerk
Comment=Build contraptions that solve puzzles
Exec="$command"
Icon=$icon
Terminal=false
Categories=Game;LogicGame;
ENTRY
if [ "${2:-}" = --can-uninstall ]; then
    cat >> "$entry" << ENTRY
Actions=uninstall;

[Desktop Action uninstall]
Name=Uninstall Wonderwerk
Exec="$command" --uninstall --in-window
ENTRY
fi
if command -v update-desktop-database > /dev/null; then
    update-desktop-database "$data/applications" 2> /dev/null || true
fi
echo "Wonderwerk is in the menu now, under Games. It starts $command."
echo "To take it out again, delete $entry and $icon."
