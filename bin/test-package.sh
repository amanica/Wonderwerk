#!/usr/bin/env bash
# Runs the packaged game's self-test in a container without Julia. Run bin/package.sh first.
set -euo pipefail

cd "$(dirname "$0")/.."
image=wonderwerk-clean-machine
game="$PWD/dist/wonderwerk-linux-$(uname -m).run"
pictures="$PWD/dist/self-test"

mkdir -p "$pictures"
podman build --quiet --tag "$image" --file packaging/Containerfile packaging > /dev/null
run_self_test() {
    podman run --rm --network none "${@:2}" \
        --volume "$game:/wonderwerk.run:ro,Z" --volume "$pictures:/pictures:Z" "$image" \
        timeout 120 xvfb-run --auto-servernum --server-args='-screen 0 1280x1024x24' \
        /wonderwerk.run --self-test "/pictures/$1.png"
    echo "Picture: $pictures/$1.png"
}

run_self_test clean-machine
echo "Now like an old graphics card, where the first try fails:"
# The cache is kept, so that the second start can use what the first one found out.
cache=$(mktemp -d)
old_card=(--env MESA_GL_VERSION_OVERRIDE=2.1 --env XDG_CACHE_HOME=/cache --volume "$cache:/cache:Z")
run_self_test old-graphics-card "${old_card[@]}"
echo "Again, now that it knows to start without the graphics card:"
again=$(run_self_test old-graphics-card-again "${old_card[@]}" 2>&1)
echo "$again"
# The game unpacks read-only files, owned by the container's user.
podman unshare rm -rf "$cache"
if grep -q "Trying again" <<< "$again"; then
    echo "It tried the graphics card again: FAILED"
    exit 1
fi

echo "Installs itself with a menu item, which then plays without the downloaded file:"
home=$(mktemp -d)
installed=$(podman run --rm --network none --env HOME=/home/player --volume "$home:/home/player:Z" \
    --volume "$game:/wonderwerk.run:ro,Z" "$image" sh -c '
        timeout 120 xvfb-run --auto-servernum /wonderwerk.run --self-test "" > /dev/null 2>&1
        entry="$HOME/.local/share/applications/wonderwerk.desktop"
        command=$(sed -n "s/^Exec=\"\(.*\)\"$/\1/p" "$entry" 2> /dev/null)
        case "$command" in
        "") echo "menu item: FAILED" ;;
        /wonderwerk.run) echo "menu item starts the downloaded file: FAILED" ;;
        *) timeout 120 xvfb-run --auto-servernum "$command" --self-test "" ;;
        esac
        echo "A newer version installs over it:"
        line=$(grep -a -n -m1 "^version=" /wonderwerk.run | cut -d: -f1)
        { head -n $((line - 1)) /wonderwerk.run; echo version=newer; tail -n +$((line + 1)) /wonderwerk.run; } > /tmp/newer.run
        chmod +x /tmp/newer.run
        /tmp/newer.run --install > /dev/null
        games=$(ls -d "$HOME"/.local/share/wonderwerk/game-*)
        [ "$games" = "$HOME/.local/share/wonderwerk/game-newer" ] || echo "old version left or new one missing: FAILED"
        timeout 120 xvfb-run --auto-servernum "$command" --self-test "" | grep "puzzle solved"
        echo "An update the game downloaded is installed when it starts:"
        update="$HOME/.cache/wonderwerk/update.run"
        mkdir -p "$(dirname "$update")"
        { head -n $((line - 1)) /wonderwerk.run; echo version=newest; tail -n +$((line + 1)) /wonderwerk.run; } > "$update"
        timeout 120 xvfb-run --auto-servernum "$command" --self-test "" | grep "puzzle solved"
        games=$(ls -d "$HOME"/.local/share/wonderwerk/game-*)
        [ "$games" = "$HOME/.local/share/wonderwerk/game-newest" ] || echo "update not installed: FAILED"
        [ ! -e "$update" ] || echo "update left behind: FAILED"
        echo "Uninstalls, keeping what the player asks to keep:"
        grep -q "^Exec=.* --uninstall --in-window$" "$entry" || echo "no uninstall in the menu: FAILED"
        saves="$HOME/.wonderwerk"
        mkdir -p "$saves/oupas-workshop" "$saves/log" && touch "$saves/oupas-workshop/the-gate.txt" "$saves/log/today.log"
        printf "n\n" | "$command" --uninstall > /dev/null
        [ -e "$HOME/.local/share/wonderwerk/current" ] || echo "uninstalled without a yes: FAILED"
        printf "y\ny\nn\n" | "$command" --uninstall > /dev/null
        [ ! -e "$HOME/.local/share/wonderwerk" ] || echo "game left: FAILED"
        [ ! -e "$entry" ] || echo "menu item left: FAILED"
        [ ! -e "$HOME/.cache/wonderwerk" ] || echo "cache left: FAILED"
        [ -e "$saves/oupas-workshop/the-gate.txt" ] || echo "progress not kept: FAILED"
        [ ! -e "$saves/log" ] || echo "logs kept: FAILED"
        /wonderwerk.run --install > /dev/null
        printf "y\nn\n" | /wonderwerk.run --uninstall > /dev/null
        [ ! -e "$saves" ] || echo "progress kept: FAILED"
        echo "uninstalled: ok"' 2>&1)
echo "$installed"
podman unshare rm -rf "$home"
if grep -q "FAILED" <<< "$installed" || ! grep -q "puzzle solved: ok" <<< "$installed" ||
    ! grep -q "uninstalled: ok" <<< "$installed"; then
    echo "Installing: FAILED"
    exit 1
fi
