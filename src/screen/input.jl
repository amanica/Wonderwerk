function is_clickable(game::Game, at::Point)
    index = card_at(game, at)
    is_packaged() && contains(update_area(game), at) && has_newer_version() && return true
    is_on_help(game, at) && return true
    contains(player_button(game), at) && return true
    return index !== nothing && is_unlocked(game, index)
end
is_clickable(workbench::Workbench, at::Point) =
    workbench.held !== nothing ||
    workbench.stretch !== nothing ||
    workbench.tool != NO_TOOL ||
    tool_at(workbench, at) != NO_TOOL ||
    handle_at(workbench, at) !== nothing ||
    movable_at(workbench, at) !== nothing ||
    spot_at(workbench, at) !== nothing ||
    box_at(workbench, at) !== nothing ||
    zoom_action_at(workbench, at) !== nothing ||
    is_on_slider(workbench, at) ||
    is_on_close(workbench, at) ||
    any(
        area -> contains(area, to_panel(workbench, at)),
        (PLAY_BUTTON, RESET_BUTTON, START_OVER_BUTTON),
    )

const KEY_SCROLL = 12.0
# One card for each notch of the wheel.
const LIST_WHEEL_STEP = 48.0

either_down(left, right) = Raylib.is_key_down(left) || Raylib.is_key_down(right)

# The wheel scrolls what is under the mouse. With Shift it goes sideways, with Ctrl it zooms.
function handle_scrolling!(workbench::Workbench, at::Point)
    view = workbench.view
    wheel = Raylib.wheel()
    if either_down(Raylib.LEFT_CONTROL, Raylib.RIGHT_CONTROL)
        zoom!(workbench, wheel_zoom(wheel), at)
        Raylib.is_key_pressed(Int('0')) && act!(workbench, SHOW_ALL)
    elseif contains(panel(view), at)
        scroll_panel!(workbench, -PANEL_WHEEL_STEP * wheel.y)
    else
        is_shifted = either_down(Raylib.LEFT_SHIFT, Raylib.RIGHT_SHIFT)
        scroll_smoothly!(workbench, 1 / view.zoom * wheel_scroll(view, wheel, is_shifted))
    end
    across = Raylib.is_key_down(Raylib.RIGHT_ARROW) - Raylib.is_key_down(Raylib.LEFT_ARROW)
    up = Raylib.is_key_down(Raylib.UP_ARROW) - Raylib.is_key_down(Raylib.DOWN_ARROW)
    scroll!(workbench, KEY_SCROLL / view.zoom * Point(across, up))
    return nothing
end

function handle_keys!(game::Game, workbench::Workbench)
    is_key(key::Char) = Raylib.is_key_pressed(Int(key))
    Raylib.is_key_pressed(Raylib.SPACE) && play_or_pause!(workbench)
    is_key('R') && rewind_or_undo!(workbench)
    Raylib.is_key_pressed(Raylib.BACKSPACE) && start_over!(game)
    is_key('Q') && act!(workbench, TURN_ANTICLOCKWISE)
    is_key('E') && act!(workbench, TURN_CLOCKWISE)
    is_key('X') && put_back!(workbench)
    is_key('N') && next_puzzle!(game)
    either_down(Raylib.LEFT_CONTROL, Raylib.RIGHT_CONTROL) && is_key('S') && save_now!(game)
    IS_TRIMMED || (Raylib.is_key_pressed(Raylib.TAB) && toggle_editing!(game))
    return nothing
end

function handle_editing_keys!(game::Game, editor::Editor)
    is_key(key::Char) = Raylib.is_key_pressed(Int(key))
    is_key('Q') && turn!(editor, -1)
    is_key('E') && turn!(editor, 1)
    is_key('=') && resize!(editor, 1)
    is_key('-') && resize!(editor, -1)
    is_key('M') && change_role!(editor)
    (Raylib.is_key_pressed(Raylib.DELETE) || is_key('X')) && remove!(editor)
    is_ctrl = either_down(Raylib.LEFT_CONTROL, Raylib.RIGHT_CONTROL)
    is_ctrl && is_key('S') && save!(editor)
    is_shifted = either_down(Raylib.LEFT_SHIFT, Raylib.RIGHT_SHIFT)
    is_ctrl && is_key('Z') && (is_shifted ? redo!(editor) : undo!(editor))
    is_ctrl && is_key('Y') && redo!(editor)
    Raylib.is_key_pressed(Raylib.TAB) && toggle_editing!(game)
    return nothing
end

# The view scrolls and zooms as when playing; the mouse moves the parts and the crown.
function handle_editing!(game::Game, workbench::Workbench, editor::Editor, at::Point)
    if editor.is_picking
        view, picker = workbench.view, editor.picker
        scroll_picker!(editor, view, -round(Int, Raylib.wheel().y))
        Raylib.is_down(Raylib.LEFT) ? drag_dialog!(picker, board(view), at) : release_dialog!(picker)
        is_on =
            picture_at(editor, view, at) !== nothing || contains(picker_close(editor, view), at) ||
            is_on_dialog_title(picker, board(view), at)
        Raylib.cursor(is_on ? Raylib.HAND : Raylib.ARROW)
        return nothing
    end
    handle_scrolling!(workbench, at)
    explore!(workbench, at)
    world = to_world(workbench.view, at)
    Raylib.is_down(Raylib.LEFT) && drag!(editor, at, world)
    if Raylib.is_released(Raylib.LEFT)
        drop!(editor, at, contains(board(workbench.view), at))
        workbench.tool = NO_TOOL
    end
    # A drag is one change, kept once the mouse lets go.
    Raylib.is_down(Raylib.LEFT) || remember!(editor)
    is_over =
        editor_button_at(workbench, at) !== nothing || edit_spot_at(editor, workbench.view, at) !== nothing ||
        size_handle_at(editor, workbench.view, at) !== nothing ||
        is_over_shelf(editor, at) || part_at(editor, world) !== nothing
    Raylib.cursor(is_over || is_on_help(game, at) ? Raylib.HAND : Raylib.ARROW)
    handle_editing_keys!(game, editor)
    return nothing
end

function handle_players!(game::Game, at::Point)
    while (code = Raylib.char_pressed()) > 0
        type_name!(game, string(Char(code)))
    end
    Raylib.is_key_pressed(Raylib.BACKSPACE) && erase_letter!(game)
    (Raylib.is_key_pressed(Raylib.ENTER) || Raylib.is_key_pressed(Raylib.KEYPAD_ENTER)) && finish_name!(game)
    Raylib.is_key_pressed(Raylib.ESCAPE) && escape!(game)
    d, shown = game.players_dialog, players_board(game)
    scroll_dialog!(d, shown, player_rows(game), -round(Int, Raylib.wheel().y))
    Raylib.is_down(Raylib.LEFT) ? drag_dialog!(d, shown, at) : release_dialog!(d)
    is_on = player_at(game, at) !== nothing || contains(players_close(game), at) || is_on_dialog_title(d, shown, at)
    Raylib.cursor(is_on ? Raylib.HAND : Raylib.ARROW)
    return nothing
end

function handle_input!(game::Game)
    window = Raylib.window_size()
    window == game.window || resize!(game, window.x, window.y)
    at = Raylib.mouse()
    playing = game.workbench
    playing === nothing || sense_finger!(playing, at, Raylib.is_down(Raylib.LEFT))
    editor = game.editor
    if editor !== nothing
        editor.is_adding = either_down(Raylib.LEFT_CONTROL, Raylib.RIGHT_CONTROL)
        editor.is_boxing = either_down(Raylib.LEFT_SHIFT, Raylib.RIGHT_SHIFT)
    end
    Raylib.is_pressed(Raylib.LEFT) && click!(game, at)
    # A name is being typed, so no letter does what it usually does.
    game.is_choosing_player && return handle_players!(game, at)
    (Raylib.is_key_pressed(Int('H')) || Raylib.is_key_pressed(Raylib.F1)) && toggle_help!(game)
    Raylib.is_key_pressed(Raylib.ESCAPE) && (game.is_helping || game.workbench !== nothing) && escape!(game)
    # The help covers the screen, so nothing under it is played with.
    game.is_helping && (Raylib.cursor(Raylib.ARROW); return nothing)
    is_on_update =
        playing === nothing && is_packaged() && contains(update_area(game), at) && has_newer_version()
    is_on_update && Raylib.is_pressed(Raylib.LEFT) && click_update!()
    workbench = game.workbench
    if workbench === nothing
        down = Raylib.is_key_down(Raylib.DOWN_ARROW) - Raylib.is_key_down(Raylib.UP_ARROW)
        scroll_puzzles!(game, -LIST_WHEEL_STEP * Raylib.wheel().y + KEY_SCROLL * down)
        point_at_list!(game, at, Raylib.is_down(Raylib.LEFT))
        point_at_preview!(game, at)
        Raylib.cursor(is_clickable(game, at) ? Raylib.HAND : Raylib.ARROW)
        return nothing
    end
    editor = game.editor
    IS_TRIMMED || editor === nothing || return handle_editing!(game, workbench, editor, at)
    if game.is_choosing_save
        scroll_saves!(game, -round(Int, Raylib.wheel().y))
        Raylib.is_down(Raylib.LEFT) ? drag_saves!(game, at) : release_saves!(game)
        show_save!(game, at)
        is_on =
            save_at(game, at) !== nothing || contains(saves_close(game), at) ||
            is_on_dialog_title(game.saves_dialog, saves_board(game), at)
        Raylib.cursor(is_on ? Raylib.HAND : Raylib.ARROW)
        return nothing
    end
    handle_scrolling!(workbench, at)
    explore!(workbench, at)
    drag!(workbench, to_world(workbench.view, at))
    Raylib.is_released(Raylib.LEFT) && drop!(workbench, at)
    hover!(workbench, at)
    is_on_button = is_on_help(game, at) || is_on_saves_button(game, at) || is_on_save_now_button(game, at)
    Raylib.cursor(is_clickable(workbench, at) || is_on_button ? Raylib.HAND : Raylib.ARROW)
    handle_keys!(game, workbench)
    return nothing
end
