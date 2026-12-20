#!/bin/sh
# Runs the game, given as a command with its arguments. Without a window it tries again without the graphics card.
code=0
"$@" || code=$?
[ "$code" -eq 3 ] || exit "$code"
# Older graphics cards have no OpenGL 3.3, but Mesa can draw on the processor instead.
echo "No window. Trying again without the graphics card; the game may be slower."
unset MESA_GL_VERSION_OVERRIDE
export LIBGL_ALWAYS_SOFTWARE=1 __GLX_VENDOR_LIBRARY_NAME=mesa
exec "$@"
