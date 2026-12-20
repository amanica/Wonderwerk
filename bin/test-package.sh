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
run_self_test old-graphics-card --env MESA_GL_VERSION_OVERRIDE=2.1
