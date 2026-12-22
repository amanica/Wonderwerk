using Preferences: @load_preference

# Set only for the packaged game, which is compiled with juliac --trim.
const IS_TRIMMED = @load_preference("bundled_libraries", false)

# The packaged game finds its libraries by name, because the _jll packages cannot be trimmed.
@static if IS_TRIMMED
    const libchipmunk = Sys.iswindows() ? "libchipmunk.dll" : "libchipmunk.so.7"
    const libraylib = Sys.iswindows() ? "raylib.dll" : "libraylib.so.600"
    const libcurl = Sys.iswindows() ? "libcurl-4.dll" : "libcurl.so.4"
else
    using Chipmunk_jll: libchipmunk
    using Raylib_jll: libraylib
    using LibCURL_jll: libcurl
end
