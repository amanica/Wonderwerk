#!/usr/bin/env bash
# Runs the packaged game's self-test in a container without Julia. Run bin/package.sh first.
set -euo pipefail

cd "$(dirname "$0")/.."
image=wonderwerk-clean-machine
game="$PWD/dist/wonderwerk-linux-$(uname -m).run"
pictures="$PWD/dist/self-test"

mkdir -p "$pictures"
podman build --quiet --tag "$image" --file packaging/Containerfile packaging > /dev/null
podman run --rm --network none \
    --volume "$game:/wonderwerk.run:ro,Z" --volume "$pictures:/pictures:Z" "$image" \
    timeout 120 xvfb-run --auto-servernum --server-args='-screen 0 1280x1024x24' \
    /wonderwerk.run --self-test /pictures/clean-machine.png
echo "Picture: $pictures/clean-machine.png"
