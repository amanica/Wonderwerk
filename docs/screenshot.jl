# Makes the screenshot for the README: a puzzle halfway through its first solution.
# bin/screenshot.sh runs it.
using Wonderwerk
const W = Wonderwerk

const PUZZLE, FRAMES = "Shut tight", 120

W.open_window("Wonderwerk")
@ccall W.Raylib.libraylib.SetWindowSize(1280::Cint, 720::Cint)::Cvoid
game, textures = W.Game(), W.Textures()
away = W.Point(-100, -100)
for frame in 1:20
    W.handle_input!(game)
    if frame == 5
        W.open_puzzle!(game, findfirst(puzzle -> puzzle.title == PUZZLE, game.adventure.puzzles))
        W.carry_out!(game.workbench, first(game.workbench.puzzle.solutions))
        W.start!(game.workbench)
    end
    W.Raylib.start_frame(W.PAPER)
    W.draw(game, away, textures)
    W.Raylib.end_frame()
end
foreach(_ -> W.advance!(game, 1 / 60), 1:FRAMES)
W.Raylib.start_frame(W.PAPER)
W.draw(game, away, textures)
fresh = tempname() * ".png"
W.Raylib.save_picture(fresh)
W.Raylib.end_frame()
W.Raylib.close_window()
# Only a picture that changed is written, so that git sees no change otherwise.
kept = joinpath(@__DIR__, "src", "assets", "screenshot.png")
is_same = isfile(kept) && read(fresh) == read(kept)
is_same ? rm(fresh) : mv(fresh, kept; force=true)
println(is_same ? "The screenshot did not change" : "Made docs/src/assets/screenshot.png")
