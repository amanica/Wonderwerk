# Plays the first puzzle through raylib's own input, to check the game on any computer.

const SELF_TEST_FRAMES = 660

# Chooses the first puzzle, drags one part to where it solves the puzzle, and presses SPACE.
# `from` and `to` are in the world.
function pretend_to_play(game::Game, frame::Int, from::Point, to::Point)
    workbench = game.workbench
    point_at(p) = workbench === nothing || Raylib.pretend_mouse(to_screen(workbench.view, p))
    if frame == 10
        Raylib.pretend_mouse(middle_of(puzzle_card(1)))
    elseif frame == 12 || frame == 32
        Raylib.pretend_press(Raylib.LEFT)
    elseif frame == 14 || frame == 53
        Raylib.pretend_release(Raylib.LEFT)
    elseif frame == 20
        point_at(from)
    elseif 35 <= frame <= 50
        point_at(from + (frame - 35) / 15 * (to - from))
    elseif frame == 60
        Raylib.pretend_key(Raylib.SPACE)
    end
    return nothing
end

function report(what::String, worked::Bool)
    println(Core.stdout, what * (worked ? ": ok" : ": FAILED"))
    return worked
end

"    self_test(picture)\n\nPlay the first puzzle unattended. Saves a picture unless `picture` is empty. Returns whether all\nwent well."
function self_test(picture::String)
    open_window("Wonderwerk self-test")
    report("window", Raylib.is_window_ready()) || return false
    folder = joinpath(tempdir(), string("wonderwerk-self-test-", getpid()))
    game = Game(; folder)
    speaker = Speaker()
    textures = Textures()
    puzzle = first(game.adventure.puzzles)
    step = first(first(puzzle.solutions).steps)
    from = middle(puzzle.movable[find(puzzle.movable, step.part)].part)
    heard = false
    saved = isempty(picture)
    for frame in 1:SELF_TEST_FRAMES
        pretend_to_play(game, frame, from, step.to)
        show_frame!(game, speaker, textures, 1 / 60)
        heard |= is_audible(speaker)
        frame == 140 && !saved && (saved = Raylib.save_picture(picture))
        Raylib.end_frame()
    end
    workbench = game.workbench
    dragged =
        workbench !== nothing &&
        any(n -> n.name == step.part && distance(middle(n.part), step.to) < 2, workbench.placed)
    remembered = load_record(folder, game.adventure, puzzle).solved
    rm(folder; recursive=true, force=true)
    has_sound = Raylib.has_sound()
    Raylib.close_window()
    # Without a network there is no answer, which is no failure.
    fetch_newest()
    println(Core.stdout, "newest build: ", isempty(NEWEST[]) ? "no answer" : NEWEST[])
    results = (
        report("mouse", dragged),
        report("puzzle solved", is_done(game, 1)),
        report("progress saved", remembered),
        isempty(picture) || report("picture", saved),
        has_sound ? report("sound", heard) : report("sound device", false),
    )
    return all(results)
end
