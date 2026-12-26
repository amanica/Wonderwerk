"A part of a saved layout on its way to where it was saved."
struct Glide
    part::Movable
    from::Point
    to::Point
    from_angle::Float64
    to_angle::Float64
end

"The level that plays by itself beside the list of puzzles: one after another, or the one under the mouse."
mutable struct Preview
    index::Int
    workbench::Union{Nothing,Workbench}
    # Seconds since it began to show this puzzle.
    seconds::Float64
    pointed::Union{Nothing,Int}
    # After the puzzle as it is, the player's own layouts of it play: `layout` counts them, 0 for none.
    layouts::Vector{SavedLayout}
    layout::Int
    glides::Vector{Glide}
end
# 0 until a puzzle is picked at random to start from.
Preview() = Preview(0, nothing, 0.0, nothing, SavedLayout[], 0, Glide[])

"The whole game: choosing a puzzle, or playing one on a workbench."
mutable struct Game
    adventure::Adventure
    current::Int
    workbench::Union{Nothing,Workbench}
    # What the player did in each puzzle.
    records::Vector{PuzzleRecord}
    # The machine of the last run that was counted.
    counted_run::Union{Nothing,Machine}
    # Width and height of the window.
    window::Point
    folder::String
    # Seconds since the puzzle on the workbench was solved.
    celebrated::Float64
    # How far the list of puzzles is scrolled down, in pixels.
    list_scroll::Float64
    # Where the mouse took the handle of the list's bar, and how far the list was scrolled then.
    list_grab::Union{Nothing,Tuple{Float64,Float64}}
    was_down::Bool
    # Where the puzzles are read again on the way back to them; empty to keep them as they are.
    puzzle_folder::String
    preview::Preview
    # Where what the player does is logged; empty not to log.
    log_folder::String
    # The parts and the run as they were last logged.
    logged::Vector{Named}
    logged_run::Union{Nothing,Machine}
    is_helping::Bool
    # The draft puzzle on the workbench while its parts are edited.
    editor::Union{Nothing,Editor}
    is_choosing_save::Bool
    # The layouts saved for the puzzle on the workbench, newest first, while they are listed.
    saves::Vector{SavedLayout}
    saves_dialog::Dialog
    # The saved layout under the mouse, laid out to be shown on the board, and its file.
    save_preview::Union{Nothing,Workbench}
    previewed::String
    # Count down after a layout was saved or loaded, while its button says so.
    just_saved::Float64
    just_loaded::Float64
    # Made by the game itself since they were last played.
    sounds::Vector{Sound}
    # An older version of the puzzle, opened from a saved layout, which counts for nothing.
    is_other_version::Bool
    # The tooltip under the mouse, and how long it has been there.
    tip::String
    tip_seconds::Float64
    # Where everyone's progress is kept, and who is playing: their own progress is in `folder`.
    root::String
    player::String
    is_choosing_player::Bool
    players_dialog::Dialog
    # The name of a new player while it is typed.
    new_name::Union{Nothing,String}
    # The player whose deleting waits to be confirmed.
    player_to_delete::Union{Nothing,String}
end

"""
    Game(adventure; folder, puzzle_folder, log_folder)

Remembers what each player did under `folder`, or not at all if that is empty. Reads the puzzles again from
`puzzle_folder` whenever the player goes back to them, so that changes to the files show at once. Logs
what the player does in `log_folder`, unless that is empty.
"""
function Game(adventure::Adventure=first(adventures()); folder::String="", puzzle_folder::String="", log_folder::String="")
    player = chosen_player(folder)
    own = player_folder(folder, player)
    records = PuzzleRecord[load_record(own, adventure, puzzle) for puzzle in adventure.puzzles]
    move_old_progress!(own, adventure, records)
    return Game(
        adventure, 0, nothing, records, nothing, Point(USUAL_WIDTH, USUAL_HEIGHT), own, 0.0, 0.0, nothing, false,
        puzzle_folder, Preview(), log_folder, Named[], nothing, false, nothing, false, SavedLayout[], saves_dialog(),
        nothing, "", 0.0, 0.0, Sound[], false, "", 0.0, folder, player, false, players_dialog(), nothing, nothing,
    )
end

puzzle_card(index::Int) = Area(60, 84 + 48 * (index - 1), 700, 44)

"    puzzle_card(game, index)\n\nWhere the card of a puzzle is, with the list scrolled as it is."
function puzzle_card(game::Game, index::Int)
    card = puzzle_card(index)
    return Area(card.x, card.y - game.list_scroll, card.width, card.height)
end

"    scroll_puzzles!(game, by)\n\nScroll the list of puzzles down by `by` pixels, but not past its ends."
function scroll_puzzles!(game::Game, by::Real)
    game.list_scroll = clamp(game.list_scroll + by, 0.0, furthest_scroll(game))
    return nothing
end

# The last card stops a little above the line at the bottom.
function furthest_scroll(game::Game)
    last_card = puzzle_card(length(game.adventure.puzzles))
    return max(last_card.y + last_card.height + LIST_MARGIN - (game.window.y - HINT_HEIGHT), 0.0)
end

# Beside the cards, from the first one down to the line at the bottom.
function list_track(game::Game)
    first_card = puzzle_card(1)
    top = first_card.y
    return Area(first_card.x + first_card.width + 12, top, BAR_THICKNESS, game.window.y - HINT_HEIGHT - top)
end

const LIST_MARGIN = 8.0

"    list_bar(game)\n\nThe handle of the scroll bar beside the puzzle list, or nothing when all puzzles fit."
function list_bar(game::Game)
    furthest = furthest_scroll(game)
    furthest > 0 || return nothing
    track = list_track(game)
    whole = track.height + furthest
    return Area(track.x, track.y + game.list_scroll / whole * track.height, track.width, track.height^2 / whole)
end

"    point_at_list!(game, at, is_down)\n\nDrag the handle of the list's scroll bar, or click beside it to scroll a page."
function point_at_list!(game::Game, at::Point, is_down::Bool)
    is_pressed = is_down && !game.was_down
    game.was_down = is_down
    is_down || (game.list_grab = nothing; return nothing)
    bar = list_bar(game)
    bar === nothing && return nothing
    grab = game.list_grab
    if grab !== nothing
        mouse_y, scroll = grab
        whole = list_track(game).height + furthest_scroll(game)
        scroll_puzzles!(game, scroll + (at.y - mouse_y) * whole / list_track(game).height - game.list_scroll)
    elseif is_pressed && contains(bar, at)
        game.list_grab = (at.y, game.list_scroll)
    elseif is_pressed && contains(list_track(game), at)
        page = list_track(game).height
        scroll_puzzles!(game, at.y > bar.y ? page : -page)
    end
    return nothing
end

is_choosing(game::Game) = game.workbench === nothing
is_done(game::Game, index::Int) = game.records[index].solved

"Whether the player ever met the bonus goal of this puzzle."
has_crown(game::Game, index::Int) = game.records[index].crowned

is_draft(game::Game, index::Int) = game.adventure.puzzles[index].is_draft

"Whether every puzzle of the adventure is solved, besides drafts."
is_adventure_solved(game::Game) = all(index -> is_draft(game, index) || is_done(game, index), eachindex(game.records))

"Whether the adventure has bonus goals, and all of them were met."
function is_adventure_crowned(game::Game)
    with_bonus = [
        index for (index, puzzle) in enumerate(game.adventure.puzzles) if puzzle.bonus !== nothing && !puzzle.is_draft
    ]
    return !isempty(with_bonus) && all(index -> has_crown(game, index), with_bonus)
end

"    puzzle_record(game, index)\n\nWhat the player did in a puzzle: whether it is solved, and how long and how many runs it took."
puzzle_record(game::Game, index::Int) = game.records[index]

save_record(game::Game, index::Int) =
    save_record(game.folder, game.adventure, game.adventure.puzzles[index], game.records[index])

"Whether the puzzles page shows how hard a puzzle is: only once it has been played, so as not to put anyone off."
shows_difficulty(game::Game, index::Int) = game.records[index].runs > 0 || is_done(game, index)

# Where on a puzzle card its crown is.
# The middle of the difficulty dial, the crown and the tick or padlock at the end of a card, evenly spaced.
icon_spot(card::Area, slot::Int) = Point(card.x + card.width - 40 - 36 * (3 - slot), card.y + card.height / 2)

# How near the middle of the difficulty dial the mouse has to be to ask about it.
const DIAL_REACH = 16

function crown_area(card::Area)
    at = icon_spot(card, 2)
    return Area(at.x - 14, at.y - 14, 28, 28)
end

"A puzzle opens once all before it are solved. A solved one stays open if an earlier one changes; a draft is always open, to try it out."
is_unlocked(game::Game, index::Int) =
    is_draft(game, index) || is_done(game, index) || all(i -> is_draft(game, i) || is_done(game, i), 1:(index - 1))

# The puzzle whose card is at `at`, or nothing.
function card_at(game::Game, at::Point)
    # A card hidden under the line at the bottom cannot be clicked.
    at.y < game.window.y - HINT_HEIGHT || return nothing
    return findfirst(index -> contains(puzzle_card(game, index), at), eachindex(game.adventure.puzzles))
end

function open_puzzle!(game::Game, index::Int)
    stop_editing!(game)
    game.workbench === nothing || save_record(game, game.current)
    game.current = index
    put_on_workbench!(game, game.adventure.puzzles[index])
    log_play!(game, "open")
    return nothing
end

# The current puzzle, or another version of it that a saved layout was made for.
function put_on_workbench!(game::Game, puzzle::Puzzle)
    workbench = Workbench(puzzle)
    resize!(workbench.view, game.window.x, game.window.y)
    fit!(workbench.view)
    game.workbench = workbench
    game.logged, game.logged_run = copy.(workbench.placed), nothing
    game.is_other_version = puzzle !== game.adventure.puzzles[game.current]
    game.is_choosing_save = false
    return workbench
end

function Base.resize!(game::Game, width::Real, height::Real)
    game.window = Point(width, height)
    # A taller window may show the whole list.
    scroll_puzzles!(game, 0)
    workbench = game.workbench
    workbench === nothing || resize!(workbench.view, width, height)
    return nothing
end

function choose_puzzle!(game::Game)
    stop_editing!(game)
    game.workbench === nothing || save_record(game, game.current)
    log_changes!(game)
    log_play!(game, "close")
    game.workbench = nothing
    read_puzzles_again!(game)
    return nothing
end

# A file that cannot be read leaves the puzzles as they were, so that it can be fixed while playing.
# The packaged game has no puzzle files to read again.
function read_puzzles_again!(game::Game)
    (IS_TRIMMED || isempty(game.puzzle_folder)) && return nothing
    adventure = try
        read_adventure(game.puzzle_folder; reading=readable_file)
    catch problem
        println("Could not read the puzzles again: ", sprint(showerror, problem))
        return nothing
    end
    kept = Dict(puzzle.title => record for (puzzle, record) in zip(game.adventure.puzzles, game.records))
    game.records = map(adventure.puzzles) do puzzle
        isempty(game.folder) || return load_record(game.folder, adventure, puzzle)
        return get(kept, puzzle.title, PuzzleRecord())
    end
    game.adventure = adventure
    scroll_puzzles!(game, 0)
    return nothing
end

"""
    start_over!(game)

Undo all changes to the puzzle on the workbench. From a checkout, read it again first, so that a change to
its file shows: found by its title, or else by its place in the list.
"""
function start_over!(game::Game)
    workbench = game.workbench
    workbench === nothing && return nothing
    if IS_TRIMMED || isempty(game.puzzle_folder)
        start_over!(workbench)
        return nothing
    end
    read_puzzles_again!(game)
    puzzles = game.adventure.puzzles
    index = something(findfirst(puzzle -> puzzle.title == workbench.puzzle.title, puzzles), game.current)
    open_puzzle!(game, min(index, length(puzzles)))
    return nothing
end

can_go_on(game::Game) =
    !is_choosing(game) &&
    is_done(game, game.current) &&
    game.current < length(game.adventure.puzzles) &&
    is_unlocked(game, game.current + 1)

"Whether the player has just solved the puzzle and can go on to the next one."
function is_next_highlighted(game::Game)
    workbench = game.workbench
    return workbench !== nothing && is_solved(workbench) && can_go_on(game)
end

function next_puzzle!(game::Game)
    can_go_on(game) && open_puzzle!(game, game.current + 1)
    return nothing
end

function advance!(game::Game, seconds::Real)
    game.just_saved = max(0.0, game.just_saved - seconds)
    game.just_loaded = max(0.0, game.just_loaded - seconds)
    workbench = game.workbench
    workbench === nothing && return advance_preview!(game, seconds)
    is_editing(game) && return nothing
    log_changes!(game)
    game.is_other_version && return advance_other_version!(game, workbench, seconds)
    record = game.records[game.current]
    record.seconds += seconds
    machine = workbench.machine
    if machine !== nothing && machine !== game.counted_run
        game.counted_run = machine
        record.runs += 1
        save_record(game, game.current)
    end
    was_solved, was_crowned = is_solved(workbench), has_earned_bonus(workbench)
    # Like a film that plays faster: every step is the same, so the outcome is too.
    for _ in 1:speed(workbench)
        advance!(workbench, seconds)
        follow!(workbench, min(seconds, LONGEST_GLIDE))
    end
    game.celebrated = was_solved ? game.celebrated + seconds : 0.0
    is_solved(workbench) && !was_solved && log_play!(game, () -> ["solved", whereabouts(workbench.machine)])
    is_crowned = has_earned_bonus(workbench)
    is_solved(workbench) && (!was_solved || (is_crowned && !was_crowned)) &&
        save_layout!(game; is_solved=true, is_crowned, is_auto=true)
    if is_solved(workbench) && !record.solved
        record.solved = true
        record.seconds_to_solve, record.runs_to_solve = record.seconds, record.runs
        save_record(game, game.current)
    end
    if has_earned_bonus(workbench) && !record.crowned
        record.crowned = true
        record.seconds_to_crown, record.runs_to_crown = record.seconds, record.runs
        save_record(game, game.current)
    end
    return nothing
end

function click!(game::Game, at::Point)
    workbench = game.workbench
    if game.is_choosing_player
        press_players!(game, at)
    elseif game.is_choosing_save && workbench !== nothing
        press_saves!(game, at)
    elseif game.is_helping || is_on_help(game, at)
        toggle_help!(game)
    elseif workbench === nothing && contains(player_button(game), at)
        open_players!(game)
    elseif workbench === nothing
        index = card_at(game, at)
        index !== nothing && is_unlocked(game, index) && open_puzzle!(game, index)
    elseif is_on_close(workbench, at)
        choose_puzzle!(game)
    elseif is_on_saves_button(game, at)
        open_saves!(game)
    elseif is_on_save_now_button(game, at)
        save_now!(game)
    elseif !IS_TRIMMED && is_editing(game)
        click_editor!(game, at)
    elseif can_go_on(game) && contains(NEXT_BUTTON, to_panel(workbench, at))
        next_puzzle!(game)
    elseif !IS_TRIMMED && can_edit(game) && contains(EDIT_BUTTON, to_panel(workbench, at))
        toggle_editing!(game)
    elseif contains(START_OVER_BUTTON, to_panel(workbench, at))
        start_over!(game)
    else
        click!(workbench, at)
    end
    return nothing
end

# So that tips do not flicker past while the mouse only crosses what they explain.
const TOOLTIP_DELAY = 0.5

"    wait_for_tooltip!(game, at, seconds)\n\nThe tooltip at `at`, `seconds` later: empty until the mouse has rested there a while."
function wait_for_tooltip!(game::Game, at::Point, seconds::Real)
    words = tooltip(game, at)
    if words == game.tip
        game.tip_seconds += seconds
    else
        game.tip, game.tip_seconds = words, Float64(seconds)
    end
    return game.tip_seconds >= TOOLTIP_DELAY ? words : ""
end

function tooltip(game::Game, at::Point)
    game.is_helping && return ""
    game.is_choosing_player && return players_tip(game, at)
    is_on_help(game, at) && return "How to play (H)"
    workbench = game.workbench
    !IS_TRIMMED && is_editing(game) && game.editor.is_picking && return picker_tip(game.editor, workbench.view, at)
    if !IS_TRIMMED && is_editing(game)
        words = editor_tip(workbench, at)
        isempty(words) || return words
    end
    if workbench === nothing
        contains(player_button(game), at) && return "Change who is playing"
        index = card_at(game, at)
        is_open = index === nothing || is_unlocked(game, index)
        is_open || return "First solve the puzzles above"
        index === nothing && return ""
        puzzle, card = game.adventure.puzzles[index], puzzle_card(game, index)
        is_on_dial = !puzzle.is_draft && shows_difficulty(game, index) && distance(at, icon_spot(card, 1)) < DIAL_REACH
        is_on_dial && return "How hard this puzzle is: $(difficulty_words(difficulty(puzzle)))"
        is_on_crown = contains(crown_area(card), at)
        return puzzle.bonus !== nothing && is_on_crown ? "Bonus: $(bonus_goal(puzzle.bonus))" : ""
    end
    game.is_choosing_save && return saves_tip(game, at)
    is_on_close(workbench, at) && return "Back to the puzzles (ESC)"
    is_on_saves_button(game, at) && return "Load a saved layout: what you saved, and every solve"
    is_on_save_now_button(game, at) && return game.just_saved > 0 ? "Saved" : "Save this layout (Ctrl+S)"
    can_go_on(game) && contains(NEXT_BUTTON, to_panel(workbench, at)) && return "Next puzzle (N)"
    return tooltip(workbench, at)
end

"Whether the last puzzle is solved, so that only the way back is left."
function is_close_highlighted(game::Game)
    workbench = game.workbench
    return workbench !== nothing &&
           is_solved(workbench) &&
           game.current == length(game.adventure.puzzles)
end

"    hint(game)\n\nThe line at the bottom of the screen."
function hint(game::Game)
    workbench = game.workbench
    workbench === nothing || return hint(workbench)
    is_adventure_solved(game) && return "All solved! Click a puzzle to play it again."
    return "Click a puzzle to play it."
end

"""
    version_text(env=ENV)

Which version this is, as the launch script found it: the last commit and its time. Empty when unknown.
"""
function version_text(env::AbstractDict=ENV)
    found = get(env, "WONDERWERK_VERSION", "")
    return isempty(found) ? "" : "Version $found"
end

"""
    is_newer_available(version, newest)

Whether `newest`, the full commit id of the newest build, is another commit than `version`, this build's
version text. False when either is unknown.
"""
function is_newer_available(version::AbstractString, newest::AbstractString)
    words = split(version)
    found = strip(newest)
    (isempty(words) || isempty(found)) && return false
    return !startswith(found, first(words))
end

const DOWNLOAD_PAGE = "https://github.com/amanica/Wonderwerk/releases/tag/latest"
# GitHub's answer about the tag of the newest build names its commit.
const NEWEST_ANSWER = "https://api.github.com/repos/amanica/Wonderwerk/git/ref/tags/latest"
const ASKING_EVERY = 3600.0
const LAST_ASKED = Ref(-Inf)

# The commit in GitHub's answer about a tag: the first "sha" in it.
function newest_commit(answer::AbstractString)
    key = findfirst("\"sha\"", answer)
    key === nothing && return ""
    rest = answer[(last(key) + 1):end]
    start = findfirst(c -> c in "0123456789abcdef", rest)
    start === nothing && return ""
    found = rest[start:min(start + 39, lastindex(rest))]
    return length(found) == 40 && all(c -> c in "0123456789abcdef", found) ? found : ""
end

"    is_time_to_ask(last_asked, now)\n\nWhether to ask GitHub again: the first time, and then once an hour."
is_time_to_ask(last_asked::Real, now::Real) = now - last_asked >= ASKING_EVERY

"    ask_for_newer!()\n\nStart asking GitHub which build is the newest, when it is time to. Not without a version."
function ask_for_newer!()
    isempty(get(ENV, "WONDERWERK_VERSION", "")) && return nothing
    is_time_to_ask(LAST_ASKED[], time()) || return nothing
    LAST_ASKED[] = time()
    start_asking!(NEWEST_ANSWER)
    return nothing
end

"    fetch_newest()\n\nAsk GitHub which build is the newest, and wait for the answer."
function fetch_newest()
    start_asking!(NEWEST_ANSWER)
    started = time()
    while is_asking() && time() - started < ASKING_PATIENCE + 1
        keep_asking!()
        Libc.systemsleep(0.02)
    end
    return nothing
end

"    is_packaged()\n\nWhether this is the packaged game, which main.jl in packaging/ starts."
is_packaged() = get(ENV, "WONDERWERK_PACKAGED", "") == "yes"

"    has_newer_version()\n\nWhether GitHub has a newer build than this one."
has_newer_version() = is_newer_available(get(ENV, "WONDERWERK_VERSION", ""), NEWEST[])

"Where the version shows, at the right of the bottom line of the puzzle list."
update_area(game::Game) = Area(game.window.x - 470, game.window.y - HINT_HEIGHT, 470, HINT_HEIGHT)

"    take_sounds!(game)\n\nThe sounds the game itself made since the last call, such as saving."
function take_sounds!(game::Game)
    sounds = game.sounds
    game.sounds = Sound[]
    return sounds
end
