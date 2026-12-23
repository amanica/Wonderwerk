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
W.Raylib.save_picture(joinpath(@__DIR__, "src", "assets", "screenshot.png"))
W.Raylib.end_frame()
W.Raylib.close_window()
