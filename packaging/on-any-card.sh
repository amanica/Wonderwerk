#!/bin/sh
# Runs the game, given as a command with its arguments. Without a window it tries again without the graphics card.
remembered="${XDG_CACHE_HOME:-$HOME/.cache}/wonderwerk/draws-on-processor"

draw_on_processor() {
    unset MESA_GL_VERSION_OVERRIDE
    export LIBGL_ALWAYS_SOFTWARE=1 __GLX_VENDOR_LIBRARY_NAME=mesa
}

# Starting twice takes long, so a computer that needed it once starts that way from then on.
if [ -e "$remembered" ]; then
    draw_on_processor
    exec "$@"
fi
code=0
"$@" || code=$?
[ "$code" -eq 3 ] || exit "$code"
# Older graphics cards have no OpenGL 3.3, but Mesa can draw on the processor instead.
echo "No window. Trying again without the graphics card; the game may be slower."
echo "From now on it starts that way; delete $remembered to try the graphics card again."
mkdir -p "$(dirname "$remembered")" && touch "$remembered"
draw_on_processor
exec "$@"
