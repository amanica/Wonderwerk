# Builds dist/windows/wonderwerk, and the installer if Inno Setup is there. Run it on Windows:
#     julia --project=packaging packaging/package-windows.jl

using Downloads: Downloads
using SHA: sha256
using TOML: TOML
using JuliaC: JuliaC
using Chipmunk_jll, GLFW_jll, Raylib_jll

const ROOT = dirname(@__DIR__)
const DIST = joinpath(ROOT, "dist", "windows")
const APP = joinpath(DIST, "wonderwerk")
const PROGRAM = joinpath(APP, "bin", "wonderwerk.exe")

function compile()
    # The program keeps the version it was made from; see main.jl.
    ENV["WONDERWERK_VERSION"] = readchomp(`bash $(joinpath(@__DIR__, "version.sh")) $ROOT`)
    # "generic" because the other computer may have an older processor.
    options = [
        "--output-exe", "wonderwerk", "--project", @__DIR__, "--bundle", APP,
        "--trim=safe", "--experimental", "--cpu-target", "generic",
        joinpath(@__DIR__, "main.jl"),
    ]
    cd(() -> JuliaC.main(options), DIST)
    isfile(PROGRAM) || error("the compiler did not make $PROGRAM")
    # The game loads its own libraries by name, from next to the program.
    rm(joinpath(APP, "share", "julia", "artifacts"); recursive=true, force=true)
    return nothing
end

function copy_game_libraries()
    for path in (Raylib_jll.libraylib_path, Chipmunk_jll.libchipmunk_path, GLFW_jll.libglfw_path)
        cp(path, joinpath(APP, "bin", basename(path)); force=true)
    end
    run(`$(Base.julia_cmd()) --project=$(@__DIR__) $(joinpath(@__DIR__, "copy-curl.jl")) $(joinpath(APP, "bin"))`)
    return nothing
end

function copy_licences()
    into = mkpath(joinpath(APP, "licences"))
    for package in (Raylib_jll, Chipmunk_jll, GLFW_jll)
        licences = joinpath(package.artifact_dir, "share", "licenses")
        for (folder, _, names) in walkdir(licences), name in names
            cp(joinpath(folder, name), joinpath(into, "$(basename(folder))-$name"); force=true)
        end
    end
    cp(joinpath(dirname(Sys.BINDIR), "LICENSE.md"), joinpath(into, "julia.md"); force=true)
    cp(joinpath(@__DIR__, "THIRD-PARTY.md"), joinpath(into, "THIRD-PARTY.md"); force=true)
    cp(joinpath(ROOT, "LICENSE"), joinpath(APP, "LICENSE.txt"); force=true)
    return nothing
end

# Marks the program as one with its own window, so that Windows opens no text window beside it.
function hide_text_window()
    open(PROGRAM, "r+") do file
        seek(file, 0x3c)
        header = read(file, UInt32)
        seek(file, header)
        read(file, UInt32) == 0x00004550 || error("$PROGRAM is not a Windows program")
        subsystem = header + 24 + 68
        seek(file, subsystem)
        read(file, UInt16) == 3 || error("$PROGRAM is not a text program")
        seek(file, subsystem)
        write(file, UInt16(2))
    end
    return nothing
end

const RCEDIT = "https://github.com/electron/rcedit/releases/download/v2.0.0/rcedit-x64.exe"
const RCEDIT_SHA256 = "3e7801db1a5edbec91b49a24a094aad776cb4515488ea5a4ca2289c400eade2a"

# The compiler gives the program no icon; rcedit puts one in, for Explorer, the taskbar and shortcuts.
function add_icon()
    rcedit = joinpath(DIST, "rcedit-x64.exe")
    Downloads.download(RCEDIT, rcedit)
    bytes2hex(open(sha256, rcedit)) == RCEDIT_SHA256 || error("$RCEDIT is not the one expected")
    run(`$rcedit $PROGRAM --set-icon $(joinpath(@__DIR__, "wonderwerk.ico"))`)
    rm(rcedit)
    return nothing
end

function make_installer()
    places = [get(ENV, name, "") for name in ("ProgramFiles(x86)", "ProgramFiles", "LOCALAPPDATA")]
    folders = [joinpath(place, "Inno Setup 6") for place in places]
    push!(folders, joinpath(places[3], "Programs", "Inno Setup 6"))
    index = findfirst(folder -> isfile(joinpath(folder, "ISCC.exe")), folders)
    if index === nothing
        println("Inno Setup 6 was not found, so there is no installer.")
        return nothing
    end
    version = TOML.parsefile(joinpath(ROOT, "Project.toml"))["version"]
    compiler = joinpath(folders[index], "ISCC.exe")
    run(`$compiler /Qp /DVersion=$version $(joinpath(@__DIR__, "installer.iss"))`)
    return nothing
end

rm(DIST; recursive=true, force=true)
mkpath(DIST)
compile()
copy_game_libraries()
copy_licences()
hide_text_window()
add_icon()
make_installer()
println("Made ", DIST)
