#!/bin/sh
# Wonderwerk: this file holds the whole game. It installs the game for this user, with a menu item,
# and then plays. Run it with --install to install without playing, or --uninstall to take it out again.
set -eu

version=@VERSION@
home="${XDG_DATA_HOME:-$HOME/.local/share}/wonderwerk"
app="$home/game-$version"

if [ "${1:-}" = --uninstall ]; then
    [ -x "$home/current/wonderwerk" ] && exec "$home/current/wonderwerk" --uninstall
    echo "Wonderwerk is not installed."
    exit 0
fi

if [ ! -x "$app/wonderwerk" ]; then
    mkdir -p "$home"
    unpacking=$(mktemp -d "$home/unpacking-XXXXXX")
    trap 'rm -rf "$unpacking"' EXIT
    tail -n +@FIRST_LINE@ "$0" | tar -xzf - -C "$unpacking"
    [ -e "$app" ] || mv "$unpacking/wonderwerk" "$app"
    rm -rf "$unpacking"
    trap - EXIT
    # The menu starts whichever version is current, so an update keeps it.
    ln -sfn "game-$version" "$home/current"
    for old in "$home"/game-*; do
        [ "$old" = "$app" ] || rm -rf "$old"
    done
    # Where earlier versions unpacked.
    rm -rf "${XDG_CACHE_HOME:-$HOME/.cache}/wonderwerk"/game-*
    "$app/add-to-menu.sh" "$home/current/wonderwerk" --can-uninstall > /dev/null
    echo "Wonderwerk is installed in $home and is in the menu, under Games."
fi
[ "${1:-}" = --install ] && exit 0
exec "$app/wonderwerk" "$@"
