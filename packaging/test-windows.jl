# Installs the game from dist/windows like a player would, and lets it play by itself.
#     julia --project=packaging packaging/test-windows.jl

using Raylib_jll: Raylib_jll

const DIST = joinpath(dirname(@__DIR__), "dist", "windows")
const SETUP = joinpath(DIST, "wonderwerk-windows-x86_64-setup.exe")
const PICTURE = joinpath(DIST, "self-test.png")
const PATIENCE = 180

function install(folder::String)
    run(`$SETUP /VERYSILENT /SUPPRESSMSGBOXES /NORESTART /CURRENTUSER /DIR=$folder`)
    return joinpath(folder, "bin", "wonderwerk.exe")
end

# A computer without a graphics card needs Mesa to draw. Players get no Mesa: their card does it.
function add_software_drawing(program::String)
    libraries = joinpath(Raylib_jll.Mesa_jll.artifact_dir, "bin")
    for name in readdir(libraries)
        endswith(name, ".dll") && cp(joinpath(libraries, name), joinpath(dirname(program), name))
    end
    cp(joinpath(libraries, "opengl32sw.dll"), joinpath(dirname(program), "opengl32.dll"))
    return nothing
end

function play(program::String)
    log = joinpath(DIST, "self-test.txt")
    # Without Julia's own folder on the path, as on a player's computer.
    windows = ENV["SystemRoot"]
    path = "$windows\\System32;$windows"
    command = addenv(`$program --self-test $PICTURE`, "PATH" => path, "GALLIUM_DRIVER" => "llvmpipe")
    game = run(pipeline(ignorestatus(command); stdout=log, stderr=log); wait=false)
    timedwait(() -> process_exited(game), PATIENCE) == :ok || kill(game)
    wait(game)
    println("The game ended with code ", game.exitcode)
    return readlines(log)
end

function check(lines::Vector{String})
    foreach(println, lines)
    needed = ("window", "mouse", "quest solved", "progress saved", "picture")
    missed = [name for name in needed if !("$name: ok" in lines)]
    isempty(missed) || error("the self-test failed: ", join(missed, ", "))
    # Build machines have no sound card.
    "sound: ok" in lines || println("Sound could not be checked on this computer.")
    return nothing
end

program = install(joinpath(mktempdir(), "Wonderwerk"))
get(ENV, "SOFTWARE_DRAWING", "") == "yes" && add_software_drawing(program)
check(play(program))
