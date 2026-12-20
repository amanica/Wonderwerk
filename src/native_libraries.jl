using Preferences: @load_preference

# The packaged game finds its libraries by name, because the _jll packages cannot be trimmed.
@static if @load_preference("bundled_libraries", false)
    const libchipmunk = Sys.iswindows() ? "libchipmunk.dll" : "libchipmunk.so.7"
    const libraylib = Sys.iswindows() ? "raylib.dll" : "libraylib.so.600"
else
    using Chipmunk_jll: libchipmunk
    using Raylib_jll: libraylib
end
