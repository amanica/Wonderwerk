# Plays the first quest through raylib's own input, to check the game on any computer.

const SELF_TEST_FRAMES = 660

# Chooses the first quest, drags one part to where it solves the quest, and presses SPACE.
function pretend_to_play(frame::Int, from::Point, to::Point)
    if frame == 10
        Raylib.pretend_mouse(middle_of(quest_card(1)))
    elseif frame == 12 || frame == 32
        Raylib.pretend_press(Raylib.LEFT)
    elseif frame == 14 || frame == 53
        Raylib.pretend_release(Raylib.LEFT)
    elseif frame == 20
        Raylib.pretend_mouse(from)
    elseif 35 <= frame <= 50
        Raylib.pretend_mouse(from + (frame - 35) / 15 * (to - from))
    elseif frame == 60
        Raylib.pretend_key(Raylib.SPACE)
    end
    return nothing
end

function report(what::String, worked::Bool)
    println(Core.stdout, what * (worked ? ": ok" : ": FAILED"))
    return worked
end

"    self_test(picture)\n\nPlay the first quest unattended. Saves a picture unless `picture` is empty. Returns whether all\nwent well."
function self_test(picture::String)
    Raylib.open_window(WIDTH, HEIGHT, "Wonderwerk self-test")
    report("window", Raylib.is_window_ready()) || return false
    game = Game()
    speaker = Speaker()
    quest = first(game.campaign.quests)
    step = first(first(quest.solutions).steps)
    from = middle(quest.movable[find(quest.movable, step.part)].part)
    heard = false
    saved = isempty(picture)
    for frame in 1:SELF_TEST_FRAMES
        pretend_to_play(frame, from, step.to)
        show_frame!(game, speaker, 1 / 60)
        heard |= is_audible(speaker)
        frame == 140 && !saved && (saved = Raylib.save_picture(picture))
        Raylib.end_frame()
    end
    workbench = game.workbench
    dragged =
        workbench !== nothing &&
        any(n -> n.name == step.part && distance(middle(n.part), step.to) < 2, workbench.placed)
    has_sound = Raylib.has_sound()
    Raylib.close_window()
    results = (
        report("mouse", dragged),
        report("quest solved", is_done(game, 1)),
        isempty(picture) || report("picture", saved),
        has_sound ? report("sound", heard) : report("sound device", false),
    )
    return all(results)
end
