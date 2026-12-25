# Wide enough for the longest hint on one line.
const LEAST_WIDTH = 1020
const LEAST_HEIGHT = 560

function open_window(title::String)
    Raylib.open_window(USUAL_WIDTH, USUAL_HEIGHT, LEAST_WIDTH, LEAST_HEIGHT, title)
    Raylib.is_window_ready() && Raylib.set_window_icon(ICON_PICTURE)
    return nothing
end

struct Speaker
    knock::Raylib.Sound
    chime::Raylib.Sound
    clack::Raylib.Sound
    crumble::Raylib.Sound
    pop::Raylib.Sound
    disk::Raylib.Sound
    # A disk sound waits for the fanfare's last chord, so that a solve that saves itself is heard first.
    is_disk_waiting::Base.RefValue{Bool}
    chime_started::Base.RefValue{Float64}
end
Speaker() = Speaker(
    Raylib.load_sound(wav(KNOCK)),
    Raylib.load_sound(wav(CHIME)),
    Raylib.load_sound(wav(CLACK)),
    Raylib.load_sound(wav(CRUMBLE)),
    Raylib.load_sound(wav(POP)),
    Raylib.load_sound(wav(DISK)),
    Ref(false),
    Ref(-Inf),
)

function play(speaker::Speaker, sounds::Vector{Sound})
    KNOCK in sounds && Raylib.play(speaker.knock)
    CHIME in sounds && (Raylib.play(speaker.chime); speaker.chime_started[] = time())
    CLACK in sounds && Raylib.play(speaker.clack)
    CRUMBLE in sounds && Raylib.play(speaker.crumble)
    POP in sounds && Raylib.play(speaker.pop)
    DISK in sounds && (speaker.is_disk_waiting[] = true)
    if speaker.is_disk_waiting[] && time() - speaker.chime_started[] >= DISK_AFTER_CHIME
        speaker.is_disk_waiting[] = false
        Raylib.play(speaker.disk)
    end
    return nothing
end

is_audible(speaker::Speaker) =
    Raylib.is_playing(speaker.knock) ||
    Raylib.is_playing(speaker.chime) ||
    Raylib.is_playing(speaker.clack) ||
    Raylib.is_playing(speaker.crumble) ||
    Raylib.is_playing(speaker.pop) ||
    Raylib.is_playing(speaker.disk) ||
    speaker.is_disk_waiting[]

# A stall slows the game down instead of making it jump.
const LONGEST_FRAME = 0.05

function show_frame!(game::Game, speaker::Speaker, textures::Textures, seconds::Float64)
    game.workbench === nothing && ask_for_newer!()
    keep_asking!()
    keep_downloading!()
    handle_input!(game)
    advance!(game, seconds)
    workbench = game.workbench
    at = Raylib.mouse()
    editor = game.editor
    # The editor's windows lie on the board, near its edges.
    is_on_window = !IS_TRIMMED && editor !== nothing && (editor.is_picking || is_over_shelf(editor, at))
    workbench === nothing || is_on_window || scroll_at_edge!(workbench, at, seconds)
    workbench === nothing || play(speaker, take_sounds!(workbench))
    play(speaker, take_sounds!(game))
    tip = wait_for_tooltip!(game, Raylib.mouse(), seconds)
    Raylib.start_frame(PAPER)
    draw(game, Raylib.mouse(), textures, tip)
    return nothing
end

"""
    play_game()

Open the window and let the player play. Returns the program's exit code: `NO_WINDOW` when no window
could be opened, and `UPDATING` when it closed for an update.
"""
function play_game()
    open_window("Wonderwerk")
    Raylib.is_window_ready() || return NO_WINDOW
    Raylib.maximize_window()
    game = Game(; folder=progress_folder(), puzzle_folder=puzzle_folder(is_packaged()), log_folder=log_folder(is_packaged()))
    speaker = Speaker()
    textures = Textures()
    while !Raylib.should_close() && !should_restart(game, UPDATE_STAGE[])
        show_frame!(game, speaker, textures, min(Raylib.frame_seconds(), LONGEST_FRAME))
        Raylib.end_frame()
    end
    game.workbench === nothing || save_record(game, game.current)
    Raylib.close_window()
    should_restart(game, UPDATE_STAGE[]) || return 0
    start_setup(update_file(ENV, Sys.iswindows()))
    return UPDATING
end
