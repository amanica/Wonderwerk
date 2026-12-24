# A folder: where the saved layouts are kept. Blue for a moment once one has loaded.
function draw_saves_button(mouse::Point, is_lit::Bool)
    draw_button(SAVES_BUTTON, mouse)
    at = middle_of(SAVES_BUTTON)
    ink = is_lit ? SELECTION : DARK
    Raylib.rounded_box(at.x - 9, at.y - 8, 8, 5, 1, ink)
    Raylib.box(at.x - 9, at.y - 5, 18, 13, ink)
    face = contains(SAVES_BUTTON, mouse) ? GLOW : CARD
    Raylib.box(at.x - 7, at.y - 2, 14, 2, face)
    return nothing
end

# A floppy disk, blue for a moment once it has saved.
function draw_save_now_button(mouse::Point, is_lit::Bool)
    draw_button(SAVE_NOW_BUTTON, mouse)
    at = middle_of(SAVE_NOW_BUTTON)
    ink = is_lit ? SELECTION : DARK
    face = contains(SAVE_NOW_BUTTON, mouse) ? GLOW : CARD
    Raylib.rounded_box(at.x - 9, at.y - 9, 18, 18, 2, ink)
    Raylib.box(at.x - 5, at.y - 7, 9, 5, face)
    Raylib.box(at.x + 1, at.y - 6, 2, 3, ink)
    Raylib.box(at.x - 6, at.y + 1, 12, 6, face)
    return nothing
end

function draw_save_row(game::Game, index::Int, mouse::Point)
    saved, row = game.saves[index], save_row(game, index)
    is_current = saved.hash == puzzle_hash(game.adventure.puzzles[game.current])
    draw_button(row, mouse, INVENTORY_BOX)
    color = can_load(game, saved) ? DARK : FAINT
    Raylib.text(saved.is_auto ? "$(saved.when) (auto save)" : saved.when, row.x + 12, row.y + 4, 20, color)
    count = length(saved.parts)
    words = string(saved.is_solved ? "Solved" : "Not solved", ", ", count, count == 1 ? " part" : " parts")
    is_current || (words *= ", an older puzzle")
    Raylib.text(words, row.x + 12, row.y + 24, 16, saved.is_solved ? GREEN : FAINT)
    crown = Point(row.x + 30 + Raylib.text_width(words, 16), row.y + 31)
    saved.is_crowned && draw_crown(crown, 8, DARK, true)
    delete = delete_save_button(game, index)
    draw_button(delete, mouse, CARD)
    at = middle_of(delete)
    Raylib.line(at + Point(-6, -6), at + Point(6, 6), 3.0, RED)
    Raylib.line(at + Point(-6, 6), at + Point(6, -6), 3.0, RED)
    return nothing
end

"The saved layouts of the puzzle on the workbench, to load one, save another or delete one."
function draw_saves(game::Game, mouse::Point)
    draw_dialog(game.saves_dialog, saves_board(game), length(game.saves), mouse)
    draw_text_button(save_now_button(game), "Save this layout", mouse)
    first = save_row(game, 1)
    isempty(game.saves) && Raylib.text("Nothing saved yet", first.x + 4, first.y + 8, 20, FAINT)
    for index in eachindex(game.saves)
        is_save_shown(game, index) && draw_save_row(game, index, mouse)
    end
    return nothing
end
