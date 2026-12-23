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
end
Speaker() = Speaker(
    Raylib.load_sound(wav(KNOCK)),
    Raylib.load_sound(wav(CHIME)),
    Raylib.load_sound(wav(CLACK)),
    Raylib.load_sound(wav(CRUMBLE)),
    Raylib.load_sound(wav(POP)),
)

function play(speaker::Speaker, sounds::Vector{Sound})
    KNOCK in sounds && Raylib.play(speaker.knock)
    CHIME in sounds && Raylib.play(speaker.chime)
    CLACK in sounds && Raylib.play(speaker.clack)
    CRUMBLE in sounds && Raylib.play(speaker.crumble)
    POP in sounds && Raylib.play(speaker.pop)
    return nothing
end

is_audible(speaker::Speaker) =
    Raylib.is_playing(speaker.knock) ||
    Raylib.is_playing(speaker.chime) ||
    Raylib.is_playing(speaker.clack) ||
    Raylib.is_playing(speaker.crumble) ||
    Raylib.is_playing(speaker.pop)

# A stall slows the game down instead of making it jump.
const LONGEST_FRAME = 0.05

function show_frame!(game::Game, speaker::Speaker, textures::Textures, seconds::Float64)
    game.workbench === nothing && ask_for_newer!()
    keep_asking!()
    keep_downloading!()
    handle_input!(game)
    advance!(game, seconds)
    workbench = game.workbench
    workbench === nothing || play(speaker, take_sounds!(workbench))
    Raylib.start_frame(PAPER)
    draw(game, Raylib.mouse(), textures)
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
