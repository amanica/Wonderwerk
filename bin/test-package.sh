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
        timeout 120 xvfb-run --auto-servernum "$command" --self-test "" | grep "quest solved"' 2>&1)
echo "$installed"
podman unshare rm -rf "$home"
if grep -q "FAILED" <<< "$installed" || ! grep -q "quest solved: ok" <<< "$installed"; then
    echo "Installing: FAILED"
    exit 1
fi
