# Switching the workbench between playing a draft puzzle and editing it.

"    puzzle_file(folder, title)\n\nThe file in `folder` of the puzzle with this title, or nothing."
function puzzle_file(folder::String, title::String)
    for name in sort(readdir(folder))
        (endswith(name, ".toml") && name != "adventure.toml") || continue
        path = joinpath(folder, name)
        text_at(read_toml(read(path, String)), "title", "") == title && return path
    end
    return nothing
end

"Whether the puzzle on the workbench can be edited: a draft, read from a checkout's files."
function can_edit(game::Game)
    workbench = game.workbench
    workbench === nothing && return false
    return !IS_TRIMMED && !isempty(game.puzzle_folder) && workbench.puzzle.is_draft
end

is_editing(game::Game) = game.editor !== nothing

"""
    toggle_editing!(game)

Edit the draft puzzle on the workbench, or save what was edited and play it.
"""
function toggle_editing!(game::Game)
    # The packaged game has no puzzle files to edit.
    IS_TRIMMED && return nothing
    is_editing(game) && return play_edited!(game)
    can_edit(game) || return nothing
    workbench = game.workbench
    file = puzzle_file(game.puzzle_folder, workbench.puzzle.title)
    file === nothing && return nothing
    stop!(workbench)
    # Editing needs to look closely at any puzzle; playing it again reads the puzzle afresh.
    workbench.puzzle = with_controls(workbench.puzzle, union(workbench.puzzle.controls, [ZOOMING]))
    game.editor = Editor(file, basename(game.puzzle_folder))
    return nothing
end

# Leaving the editor in any way keeps what was edited, beside the file until it is saved.
function stop_editing!(game::Game)
    IS_TRIMMED && return nothing
    editor = game.editor
    editor === nothing && return nothing
    keep!(editor)
    game.editor = nothing
    return nothing
end

function play_edited!(game::Game)
    stop_editing!(game)
    start_over!(game)
    return nothing
end

"The editor's button at `at` on the screen: a word for what it does, or a kind of part to add."
function editor_button_at(workbench::Workbench, at::Point)
    contains(panel(workbench.view), at) || return nothing
    place = to_panel(workbench.view, at)
    contains(EDITOR_PLAY_BUTTON, place) && return "play"
    contains(SAVE_BUTTON, place) && return "save"
    contains(EDITOR_RESET_BUTTON, place) && return "reset"
    contains(ROLE_BUTTON, place) && return "role"
    contains(UNDO_BUTTON, place) && return "undo"
    contains(REDO_BUTTON, place) && return "redo"
    index = findfirst(k -> contains(add_button(k), place), eachindex(ADDED_KINDS))
    return index === nothing ? nothing : ADDED_KINDS[index]
end

"A round button on the screen that changes the selected part."
struct EditSpot
    action::EditAction
    at::Point
end
const EDIT_SPOT_STEP = 38.0
const EDIT_SPOT_ROOM = SPOT_RADIUS + 4

"""
    edit_spots(editor, view)

The round buttons for the selected part: in a row above it on the board, or beside its row in the
inventory editor, where its minus button removes one.
"""
function edit_spots(editor::Editor, view::View)
    edited = editor.selected
    (edited === nothing || editor.held !== nothing || editor.is_picking) && return EditSpot[]
    actions = can_turn(edited.part) ? [EDIT_ANTICLOCKWISE, EDIT_SMALLER, EDIT_LARGER, EDIT_CLOCKWISE] : [EDIT_SMALLER, EDIT_LARGER]
    edited.part isa Prop && pushfirst!(actions, EDIT_PICTURE)
    in_row(start::Point) = [EditSpot(action, start + Point(EDIT_SPOT_STEP * (k - 1), 0)) for (k, action) in enumerate(actions)]
    if edited.role == IN_INVENTORY
        index = findfirst(group -> edited in group, groups(editor))
        (index === nothing || !editor.is_shelf_open) && return EditSpot[]
        shelf = shelf_area(editor)
        return in_row(Point(shelf.x + shelf.width + EDIT_SPOT_ROOM, middle_of(slot_area(editor, index)).y))
    end
    push!(actions, EDIT_REMOVE)
    lo, hi = bounds(edited.part)
    shown = board(view)
    top, bottom = to_screen(view, Point((lo.x + hi.x) / 2, hi.y)), to_screen(view, Point(0, lo.y))
    # Above the part and its name, unless it is too close to the top.
    y = top.y - 46 >= EDIT_SPOT_ROOM ? top.y - 46 : bottom.y + 30
    reach = EDIT_SPOT_STEP * (length(actions) - 1) / 2
    x = edited.part isa Floor ? shown.width / 2 : top.x
    x = clamp(x, reach + EDIT_SPOT_ROOM, shown.width - reach - EDIT_SPOT_ROOM)
    return in_row(Point(x - reach, clamp(y, EDIT_SPOT_ROOM, shown.height - EDIT_SPOT_ROOM)))
end

"A handle on the screen that stretches the selected part one way, or both."
struct HandleSpot
    kind::SizeHandle
    at::Point
end

function size_handles(editor::Editor, view::View)
    edited = editor.selected
    is_shown = edited !== nothing && edited.part isa Union{Prop,Basket} && edited.role != IN_INVENTORY
    (is_shown && editor.held === nothing && !editor.is_picking) || return HandleSpot[]
    return [HandleSpot(kind, to_screen(view, handle_place(edited.part, kind))) for kind in instances(SizeHandle)]
end

function size_handle_at(editor::Editor, view::View, at::Point)
    index = findfirst(handle -> distance(handle.at, at) <= HANDLE_RADIUS, size_handles(editor, view))
    return index === nothing ? nothing : size_handles(editor, view)[index]
end

function edit_spot_at(editor::Editor, view::View, at::Point)
    index = findfirst(spot -> distance(spot.at, at) <= SPOT_RADIUS, edit_spots(editor, view))
    return index === nothing ? nothing : edit_spots(editor, view)[index]
end

# Five pictures to a row, with room for the scroll bar.
picker_dialog() = Dialog("Pick a picture", 584, DIALOG_TITLE, 110, 5, 4)

picture_count(editor::Editor) = length(prop_names(editor.adventure))
picker_area(editor::Editor, view::View) = dialog_area(editor.picker, board(view))
picker_close(editor::Editor, view::View) = dialog_close(editor.picker, board(view))
picture_cell(view::View, editor::Editor, index::Int) = dialog_row(editor.picker, board(view), index)
is_cell_shown(view::View, editor::Editor, index::Int) = is_row_shown(editor.picker, board(view), index)
picture_at(editor::Editor, view::View, at::Point) = row_at(editor.picker, board(view), picture_count(editor), at)
picker_scroll_bar(editor::Editor, view::View) = dialog_scroll_bar(editor.picker, board(view), picture_count(editor))
function editor_tip(workbench::Workbench, at::Point)
    button = editor_button_at(workbench, at)
    button == "undo" && return "Undo (Ctrl+Z)"
    button == "redo" && return "Redo (Ctrl+Shift+Z)"
    button == "save" && return "Save the draft (Ctrl+S)"
    return ""
end

picker_tip(editor::Editor, view::View, at::Point) = dialog_tip(editor.picker, board(view), picture_count(editor), at)
scroll_picker!(editor::Editor, view::View, rows::Int) =
    scroll_dialog!(editor.picker, board(view), picture_count(editor), rows)

"    press_picker!(editor, view, at)\n\nPick the picture at `at`, take the card by its title, or close it when `at` is outside it."
function press_picker!(editor::Editor, view::View, at::Point)
    picker, shown = editor.picker, board(view)
    is_on_dialog_title(picker, shown, at) && return grab_dialog!(picker, at)
    index = picture_at(editor, view, at)
    index === nothing || pick!(editor, index)
    is_closing = index !== nothing || !contains(picker_area(editor, view), at) || contains(picker_close(editor, view), at)
    is_closing && (editor.is_picking = false; release_dialog!(picker))
    return nothing
end

function click_editor!(game::Game, at::Point)
    workbench, editor = game.workbench, game.editor
    view = workbench.view
    editor.is_picking && return press_picker!(editor, view, at)
    button = editor_button_at(workbench, at)
    spot = edit_spot_at(editor, view, at)
    handle = size_handle_at(editor, view, at)
    zoom_action = zoom_action_at(workbench, at)
    if button == "play"
        toggle_editing!(game)
    elseif button == "save"
        save!(editor)
    elseif button == "reset"
        reset_edits!(editor)
    elseif button == "undo"
        undo!(editor)
    elseif button == "redo"
        redo!(editor)
    elseif button == "role"
        change_role!(editor)
    elseif button !== nothing
        take_new!(editor, button, to_world(view, at))
    elseif spot !== nothing
        press_spot!(editor, spot.action, at)
    elseif handle !== nothing
        grab_handle!(editor, handle.kind, to_world(view, at))
    elseif is_over_shelf(editor, at)
        press!(editor, at, to_world(view, at))
    elseif zoom_action !== nothing
        press_zoom!(workbench, zoom_action, at)
    elseif tool_at(workbench, at) != NO_TOOL
        grab_tool!(workbench, at)
    elseif contains(board(view), at)
        press!(editor, at, to_world(view, at))
        editor.held === nothing && editor.box === nothing && !editor.is_holding_crown && press_empty_space!(workbench, at)
    end
    return nothing
end
