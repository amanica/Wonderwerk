# The player's layouts: saved when asked and whenever a puzzle is solved, listed, and loaded again.

function saves_folder(game::Game)
    isempty(game.folder) && return ""
    return saves_beside(record_file(game.folder, game.adventure, game.adventure.puzzles[game.current]))
end

# Libc.strftime cannot be trimmed.
function time_words(separator::String, between::String, sep_time::String)
    tm = Libc.TmStruct(time())
    two(n) = lpad(n, 2, '0')
    return string(tm.year + 1900, separator, two(tm.month + 1), separator, two(tm.mday), between,
        two(tm.hour), sep_time, two(tm.min), sep_time, two(tm.sec))
end

"    saved_layouts(game)\n\nThe layouts saved for the puzzle on the workbench, newest first."
function saved_layouts(game::Game)
    folder = saves_folder(game)
    (isempty(folder) || !isdir(folder)) && return SavedLayout[]
    found = SavedLayout[]
    for name in sort(filter(name -> endswith(name, ".txt"), readdir(folder)); rev=true)
        layout = read_layout(joinpath(folder, name))
        layout === nothing || push!(found, layout)
    end
    return found
end

# The puzzle's own movable parts come first in the list of placed parts; the rest were taken.
function saved_parts(workbench::Workbench)
    movable, placed = workbench.puzzle.movable, workbench.placed
    parts = SavedPart[]
    for (k, named) in enumerate(placed)
        part = named.part
        is_taken = nth_of_its_name(placed, k) > count(other -> other.name == named.name, movable)
        push!(parts, SavedPart(is_taken, named.name, part.x, part.y, part.angle, saved_length(part)))
    end
    return parts
end

"""
    save_layout!(game; is_solved, is_crowned, is_auto)

Save the parts as the player has placed them, with the puzzle as it is. The same layout is saved only once,
though it is marked solved or crowned when it is later, and no longer `is_auto` once the player saves it.
Returns the file, or nothing when there is no folder. The save button flashes when it has saved.
"""
function save_layout!(game::Game; is_solved::Bool=false, is_crowned::Bool=false, is_auto::Bool=false)
    file = write_layout!(game, is_solved, is_crowned, is_auto)
    if file !== nothing
        game.just_saved = FLASH_SECONDS
        push!(game.sounds, DISK)
    end
    return file
end

function write_layout!(game::Game, is_solved::Bool, is_crowned::Bool, is_auto::Bool)
    workbench = game.workbench
    folder = saves_folder(game)
    (workbench === nothing || isempty(folder) || game.is_other_version) && return nothing
    puzzle, parts = workbench.puzzle, saved_parts(workbench)
    hash = puzzle_hash(puzzle)
    for saved in saved_layouts(game)
        (saved.hash == hash && saved.parts == parts) || continue
        if (is_solved && !saved.is_solved) || (is_crowned && !saved.is_crowned) || (saved.is_auto && !is_auto)
            better = SavedLayout(
                saved.file, saved.when, hash, saved.is_solved || is_solved, saved.is_crowned || is_crowned,
                saved.is_auto && is_auto, parts, saved.level,
            )
            try
                write(saved.file, layout_text(better, puzzle.title))
            catch
                println(Core.stdout, "Could not mark the saved layout of \"$(puzzle.title)\" solved.")
            end
        end
        return saved.file
    end
    texts = game.adventure.texts
    level = game.current <= length(texts) ? texts[game.current] : ""
    when = time_words("-", " ", ":")
    try
        mkpath(folder)
        stamp = time_words("", "-", "")
        number = 1
        while isfile(joinpath(folder, "$stamp-$(lpad(number, 2, '0')).txt"))
            number += 1
        end
        file = joinpath(folder, "$stamp-$(lpad(number, 2, '0')).txt")
        write(file, layout_text(SavedLayout(file, when[1:16], hash, is_solved, is_crowned, is_auto, parts, level), puzzle.title))
        return file
    catch
        println(Core.stdout, "Could not save the layout of \"$(puzzle.title)\".")
        return nothing
    end
end

set_length!(ramp::Ramp, length::Float64) = (ramp.length = length; nothing)
set_length!(::Union{Ball,Seesaw,Brick}, ::Float64) = nothing

function lay_out!(part::Movable, saved::SavedPart)
    place!(part, Point(saved.x, saved.y))
    part.angle = saved.angle
    saved.length > 0 && set_length!(part, saved.length)
    return nothing
end

# The puzzle's own parts first, so that one taken from the inventory with the same name is not taken for it.
function arrange!(workbench::Workbench, parts::Vector{SavedPart})
    moved = Dict{String,Int}()
    for saved in parts
        saved.is_taken && continue
        nth = get(moved, saved.name, 0) + 1
        moved[saved.name] = nth
        index = find_nth(workbench.placed, saved.name, nth)
        index === nothing || lay_out!(workbench.placed[index].part, saved)
    end
    for saved in parts
        saved.is_taken || continue
        index = find(workbench.inventory, saved.name)
        index === nothing && continue
        named = popat!(workbench.inventory, index)
        lay_out!(named.part, saved)
        push!(workbench.placed, named)
    end
    return nothing
end

# The puzzle as the layout was saved with it; nothing when that cannot be read.
function other_version(game::Game, saved::SavedLayout)
    isempty(saved.level) && return nothing
    current = game.adventure.puzzles[game.current]
    puzzle = try
        read_puzzle(saved.level)
    catch
        return nothing
    end
    isempty(game.adventure.name) || (puzzle = owned_pictures(puzzle, game.adventure.name))
    return with_controls(puzzle, current.controls)
end

can_load(game::Game, saved::SavedLayout) =
    saved.hash == puzzle_hash(game.adventure.puzzles[game.current]) || !isempty(saved.level)

"""
    load_layout!(game, saved)

Put the saved parts where they were. When the puzzle has changed since, open it as it was then; solving
that counts for nothing. Returns whether it could.
"""
function load_layout!(game::Game, saved::SavedLayout)
    current = game.adventure.puzzles[game.current]
    puzzle = saved.hash == puzzle_hash(current) ? current : other_version(game, saved)
    puzzle === nothing && return false
    workbench = put_on_workbench!(game, puzzle)
    arrange!(workbench, saved.parts)
    game.logged = copy.(workbench.placed)
    log_play!(game, "load $(basename(saved.file))")
    game.just_loaded = FLASH_SECONDS
    push!(game.sounds, DISK)
    return true
end

# Room for the title and the button that saves.
saves_dialog() = Dialog("Saved layouts", 460, 96, 48, 1, 6)

saves_board(game::Game) = board(something(game.workbench).view)
saves_card(game::Game) = dialog_area(game.saves_dialog, saves_board(game))
saves_close(game::Game) = dialog_close(game.saves_dialog, saves_board(game))
save_now_button(game::Game) = (card = saves_card(game); Area(card.x + 12, card.y + 44, card.width - 24, 38))
save_row(game::Game, index::Int) = dialog_row(game.saves_dialog, saves_board(game), index)
is_save_shown(game::Game, index::Int) = is_row_shown(game.saves_dialog, saves_board(game), index)
save_at(game::Game, at::Point) = row_at(game.saves_dialog, saves_board(game), length(game.saves), at)
delete_save_button(game::Game, index::Int) = (row = save_row(game, index); Area(row.x + row.width - 34, row.y + 7, 28, 28))
scroll_saves!(game::Game, rows::Int) = scroll_dialog!(game.saves_dialog, saves_board(game), length(game.saves), rows)
drag_saves!(game::Game, at::Point) = drag_dialog!(game.saves_dialog, saves_board(game), at)
release_saves!(game::Game) = release_dialog!(game.saves_dialog)

function open_saves!(game::Game)
    game.saves = saved_layouts(game)
    game.saves_dialog.scroll = 0.0
    game.save_preview, game.previewed = nothing, ""
    game.is_choosing_save = true
    return nothing
end

function close_saves!(game::Game)
    game.is_choosing_save = false
    release_saves!(game)
    game.save_preview, game.previewed = nothing, ""
    return nothing
end

# How long the save or load button blinks blue once it has saved or loaded, as long as the disk drive sounds,
# and how often.
const FLASH_SECONDS = 0.9
const FLASH_BLINK = 0.5

"    is_lit_flash(left)\n\nWhether a blinking button is blue, with `left` seconds of blinking to go."
is_lit_flash(left::Real) = left > 0 && mod(FLASH_SECONDS - left, FLASH_BLINK) < 0.6FLASH_BLINK

"    save_now!(game)\n\nSave the layout on the workbench, as the save button and Ctrl+S do."
function save_now!(game::Game)
    save_layout!(game)
    return nothing
end

"    show_save!(game, at)\n\nShow on the board the saved layout under the mouse, if it can be loaded."
function show_save!(game::Game, at::Point)
    index = save_at(game, at)
    if index === nothing || contains(delete_save_button(game, index), at) || !can_load(game, game.saves[index])
        game.save_preview, game.previewed = nothing, ""
        return nothing
    end
    saved = game.saves[index]
    game.previewed == saved.file && return nothing
    current = game.adventure.puzzles[game.current]
    puzzle = saved.hash == puzzle_hash(current) ? current : other_version(game, saved)
    puzzle === nothing && return nothing
    preview = Workbench(puzzle)
    arrange!(preview, saved.parts)
    view = something(game.workbench).view
    if puzzle.world == view.world
        preview.view = view
    else
        resize!(preview.view, game.window.x, game.window.y)
        fit!(preview.view)
    end
    game.save_preview, game.previewed = preview, saved.file
    return nothing
end

"    press_saves!(game, at)\n\nSave, delete, or load and close, as the list's buttons and rows say; outside it, close it."
function press_saves!(game::Game, at::Point)
    if contains(saves_close(game), at) || !contains(saves_card(game), at)
        close_saves!(game)
    elseif is_on_dialog_title(game.saves_dialog, saves_board(game), at)
        grab_dialog!(game.saves_dialog, at)
    elseif contains(save_now_button(game), at)
        save_layout!(game)
        open_saves!(game)
    else
        index = save_at(game, at)
        index === nothing && return nothing
        saved = game.saves[index]
        if contains(delete_save_button(game, index), at)
            rm(saved.file; force=true)
            game.saves = saved_layouts(game)
            scroll_saves!(game, 0)
        elseif load_layout!(game, saved)
            close_saves!(game)
        end
    end
    return nothing
end

function saves_tip(game::Game, at::Point)
    tip = dialog_tip(game.saves_dialog, saves_board(game), length(game.saves), at)
    isempty(tip) || return tip
    contains(save_now_button(game), at) && return "Ctrl+S saves too"
    index = save_at(game, at)
    index === nothing && return ""
    contains(delete_save_button(game, index), at) && return "Delete this layout"
    saved = game.saves[index]
    saved.hash == puzzle_hash(game.adventure.puzzles[game.current]) && return ""
    return can_load(game, saved) ? "Opens the puzzle as it was then" : "Made for another version of this puzzle"
end

is_on_saves_button(game::Game, at::Point) =
    game.workbench !== nothing && !is_editing(game) && contains(SAVES_BUTTON, to_panel_top(something(game.workbench), at))
is_on_save_now_button(game::Game, at::Point) =
    game.workbench !== nothing && !is_editing(game) && contains(SAVE_NOW_BUTTON, to_panel_top(something(game.workbench), at))

# Another version runs as usual, but is neither counted nor saved.
function advance_other_version!(game::Game, workbench::Workbench, seconds::Real)
    for _ in 1:speed(workbench)
        advance!(workbench, seconds)
        follow!(workbench, min(seconds, LONGEST_GLIDE))
    end
    return nothing
end
