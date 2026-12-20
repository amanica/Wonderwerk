#!/bin/sh
# Wonderwerk: this file holds the whole game. It unpacks once into the cache, then plays.
set -eu

version=@VERSION@
home="${XDG_CACHE_HOME:-$HOME/.cache}/wonderwerk"
app="$home/game-$version"

if [ ! -x "$app/wonderwerk" ]; then
    mkdir -p "$home"
    unpacking=$(mktemp -d "$home/unpacking-XXXXXX")
    trap 'rm -rf "$unpacking"' EXIT
    tail -n +@FIRST_LINE@ "$0" | tar -xzf - -C "$unpacking"
    [ -e "$app" ] || mv "$unpacking/wonderwerk" "$app"
    for old in "$home"/game-*; do
        [ "$old" = "$app" ] || rm -rf "$old"
    done
    rm -rf "$unpacking"
    trap - EXIT
fi
if [ "${1:-}" = --install ]; then
    exec "$app/add-to-menu.sh" "$0"
fi
exec "$app/wonderwerk" "$@"
