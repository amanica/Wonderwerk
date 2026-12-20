using Preferences: @load_preference

# The packaged game finds its libraries by name, because the _jll packages cannot be trimmed.
@static if @load_preference("bundled_libraries", false)
    const libchipmunk = "libchipmunk.so.7"
    const libraylib = "libraylib.so.600"
else
    using Chipmunk_jll: libchipmunk
    using Raylib_jll: libraylib
end
