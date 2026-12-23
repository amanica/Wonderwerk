#!/bin/sh
# Takes the installed Wonderwerk out again: the game, its menu item, its icon and its cache. Asks
# whether to keep the saved progress and the play logs. With --in-window it asks in windows, for the menu.
set -eu

data="${XDG_DATA_HOME:-$HOME/.local/share}"
home="$data/wonderwerk"
cache="${XDG_CACHE_HOME:-$HOME/.cache}/wonderwerk"
entry="$data/applications/wonderwerk.desktop"
saves="$HOME/.wonderwerk"
in_window=no
if [ "${1:-}" = --in-window ]; then
    if command -v zenity > /dev/null; then
        in_window=yes
    elif [ ! -t 0 ] && command -v x-terminal-emulator > /dev/null; then
        exec x-terminal-emulator -e "$0"
    fi
fi

# Succeeds for yes; an empty answer takes the default, the second argument.
ask() {
    if [ "$in_window" = yes ]; then
        zenity --question --title=Wonderwerk --text="$1" 2> /dev/null
        return
    fi
    if [ "$2" = yes ]; then hint="[Y/n]"; else hint="[y/N]"; fi
    printf '%s %s ' "$1" "$hint"
    read -r answer || answer=""
    case "$answer" in
    [Yy]*) return 0 ;;
    [Nn]*) return 1 ;;
    *) [ "$2" = yes ] ;;
    esac
}

tell() {
    if [ "$in_window" = yes ]; then
        zenity --info --title=Wonderwerk --text="$1" 2> /dev/null || true
    else
        echo "$1"
    fi
}

if ! ask "Uninstall Wonderwerk?" no; then
    tell "Nothing was changed."
    exit 0
fi
keep_progress=yes
keep_logs=yes
if [ -n "$(find "$saves" -mindepth 1 -maxdepth 1 ! -name log 2> /dev/null)" ]; then
    ask "Keep your saved progress, to play on if you install it again?" yes || keep_progress=no
fi
if [ -d "$saves/log" ]; then
    ask "Keep the logs of how you played?" yes || keep_logs=no
fi

# A menu item that plays a checkout instead belongs to that checkout.
if grep -qF "$home/current/wonderwerk" "$entry" 2> /dev/null; then
    rm -f "$entry" "$data/icons/wonderwerk.svg"
    if command -v update-desktop-database > /dev/null; then
        update-desktop-database "$data/applications" 2> /dev/null || true
    fi
fi
rm -rf "$home" "$cache"
if [ "$keep_progress" = no ]; then
    find "$saves" -mindepth 1 -maxdepth 1 ! -name log -exec rm -rf {} +
fi
[ "$keep_logs" = yes ] || rm -rf "$saves/log"
rmdir "$saves" 2> /dev/null || true

if [ -d "$saves" ]; then
    tell "Wonderwerk is uninstalled. What you kept is in $saves."
else
    tell "Wonderwerk is uninstalled."
fi
