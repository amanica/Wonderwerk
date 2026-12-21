# Copies libcurl, which the game asks GitHub with, and what it loads from Julia's own folder, into the
# folder of the packaged game. Julia normally finds them there; the packaged game has to have them.
#     julia --project=packaging packaging/copy-curl.jl <folder>

using Libdl: Libdl

# Before LibCURL_jll, which loads libcurl and what it needs.
const BEFORE = Set(Libdl.dllist())

using LibCURL_jll: LibCURL_jll

into = only(ARGS)
Libdl.dlopen(LibCURL_jll.libcurl_path)
julia_libraries = realpath(Sys.iswindows() ? Sys.BINDIR : joinpath(Sys.BINDIR, "..", "lib", "julia"))
copied = 0
for path in setdiff(Libdl.dllist(), BEFORE)
    dirname(realpath(path)) == julia_libraries || continue
    cp(realpath(path), joinpath(into, basename(path)); force=true)
    println("Copied ", basename(path))
    global copied += 1
end
copied > 0 || error("found no libcurl to copy")
# For a computer without certificates of its own; see CERTIFICATES in src/asking.jl.
Sys.iswindows() || cp(joinpath(Sys.BINDIR, "..", "share", "julia", "cert.pem"), joinpath(into, "cert.pem"); force=true)
