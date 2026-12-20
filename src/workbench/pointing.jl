# Positions are on the screen.

@enum PartAction TURN_ANTICLOCKWISE PUT_BACK TURN_CLOCKWISE

"A round button next to the part under the mouse."
struct ActionSpot
    action::PartAction
    at::Point
end
const SPOT_RADIUS = 16.0


"    action_spots(workbench)\n\nThe round buttons of the part under the mouse."
function action_spots(workbench::Workbench)
    named = workbench.pointed
    named === nothing && return ActionSpot[]
    shown = board(workbench.view)
    at = to_screen(workbench.view, middle(shown_part(workbench, named)))
    center = Point(clamp(at.x, 70, shown.width - 70), clamp(at.y, 0, shown.height))
    # Above the part, unless it is too close to the top.
    side = center.y > 100 ? -1 : 1
    put_back = ActionSpot(PUT_BACK, center + Point(0, side * 62))
    can_turn = has_control(workbench, TURNING) && !(named.part isa Ball)
    spots = ActionSpot[]
    can_turn && push!(spots, ActionSpot(TURN_ANTICLOCKWISE, center + Point(-52, side * 50)))
    has_control(workbench, INVENTORY) && push!(spots, put_back)
    can_turn && push!(spots, ActionSpot(TURN_CLOCKWISE, center + Point(52, side * 50)))
    return spots
end

function spot_at(workbench::Workbench, at::Point)
    tool_at(workbench, at) == NO_TOOL || return nothing
    for spot in action_spots(workbench)
        distance(spot.at, at) <= SPOT_RADIUS && return spot
    end
    return nothing
end

# The buttons stay while the mouse is near them or the part, so that it can get to them.
const REACH_OF_SPOTS = 95.0
is_near_spots(workbench::Workbench, named::Named, at::Point) =
    distance(to_screen(workbench.view, middle(shown_part(workbench, named))), at) <= REACH_OF_SPOTS ||
    any(spot -> distance(spot.at, at) <= REACH_OF_SPOTS / 2, action_spots(workbench)) ||
    any(handle -> distance(handle, at) <= REACH_OF_SPOTS / 2, end_handles(workbench))

function movable_at(workbench::Workbench, at::Point)
    contains(board(workbench.view), at) || return nothing
    # The minimap lies on top.
    tool_at(workbench, at) == NO_TOOL || return nothing
    return part_at(workbench, to_world(workbench.view, at))
end

"    hover!(workbench, at)\n\nTell the workbench where the mouse is."
function hover!(workbench::Workbench, at::Point)
    (workbench.stretch === nothing && workbench.tool == NO_TOOL) || return nothing
    if workbench.held !== nothing
        workbench.pointed = nothing
        return nothing
    end
    spot_at(workbench, at) === nothing || return nothing
    handle_at(workbench, at) === nothing || return nothing
    named = movable_at(workbench, at)
    pointed = workbench.pointed
    if named !== nothing
        workbench.pointed = named
    elseif pointed === nothing || !is_near_spots(workbench, pointed, at)
        workbench.pointed = workbench.selected
    end
    return nothing
end

function act!(workbench::Workbench, action::PartAction)
    named = workbench.pointed
    (named === nothing || workbench.stretch !== nothing) && return nothing
    action == PUT_BACK ? put_back!(workbench) :
    turn!(workbench, named, action == TURN_CLOCKWISE ? 1 : -1)
    return nothing
end

"    click!(workbench, at)\n\nPress the mouse button at `at`: use a button, take a part, or grab one or the empty space."
function click!(workbench::Workbench, at::Point)
    hover!(workbench, at)
    spot = spot_at(workbench, at)
    handle = handle_at(workbench, at)
    pointed = workbench.pointed
    in_panel = to_panel(workbench.view, at)
    zoom_action = zoom_action_at(workbench, at)
    if zoom_action !== nothing
        act!(workbench, zoom_action)
    elseif tool_at(workbench, at) != NO_TOOL
        grab_tool!(workbench, at)
    elseif spot !== nothing
        act!(workbench, spot.action)
    elseif handle !== nothing && pointed !== nothing
        grab_end!(workbench, pointed, handle == 2, to_world(workbench.view, at))
    elseif contains(PLAY_BUTTON, in_panel)
        play_or_pause!(workbench)
    elseif contains(RESET_BUTTON, in_panel)
        stop!(workbench)
    elseif contains(START_OVER_BUTTON, in_panel)
        start_over!(workbench)
    elseif contains(board(workbench.view), at)
        grab!(workbench, to_world(workbench.view, at))
        workbench.held === nothing && press_empty_space!(workbench, at)
    else
        box = box_at(workbench, at)
        box === nothing || take!(workbench, box.index, to_world(workbench.view, at))
    end
    return nothing
end

function is_fixed_at(workbench::Workbench, at::Point)
    contains(board(workbench.view), at) || return false
    fixed, place = workbench.quest.fixed, to_world(workbench.view, at)
    return any(part -> touches(part, place), fixed.balls) ||
           any(part -> touches(part, place), fixed.ramps) ||
           any(part -> touches(part, place), fixed.seesaws)
end

"    tooltip(workbench, at)\n\nA short explanation of what is at `at`, or nothing to say."
function tooltip(workbench::Workbench, at::Point)
    zoom_action = zoom_action_at(workbench, at)
    zoom_action == ZOOM_OUT && return "Zoom out (Ctrl + wheel down)"
    zoom_action == SHOW_ALL && return "Show the whole level (Ctrl + 0)"
    zoom_action == ZOOM_IN && return "Zoom in (Ctrl + wheel up)"
    tool_at(workbench, at) == MAP && return "Click or drag to look there"
    tool_at(workbench, at) == MAP_EDGE && return "Drag to move the map"
    in_panel = to_panel(workbench.view, at)
    if contains(PLAY_BUTTON, in_panel)
        can_pause(workbench) && return "Pause (SPACE)"
        return is_finished(workbench) ? "Play again (SPACE)" : "Play (SPACE)"
    end
    contains(RESET_BUTTON, in_panel) && return "Rewind, keep my changes (R)"
    contains(START_OVER_BUTTON, in_panel) && return "Start level over (BACKSPACE)"
    spot = spot_at(workbench, at)
    if spot !== nothing
        spot.action == PUT_BACK && return "To the inventory (X)"
        return spot.action == TURN_CLOCKWISE ? "Turn clockwise (E)" : "Turn anticlockwise (Q)"
    end
    handle_at(workbench, at) === nothing || return "Drag to make longer or shorter"
    is_running(workbench) && return ""
    movable_at(workbench, at) === nothing || return ""
    return is_fixed_at(workbench, at) ? "Fixed in place" : ""
end

"    zoom!(workbench, factor, at)\n\nMake everything `factor` times as large, around `at`."
function zoom!(workbench::Workbench, factor::Real, at::Point)
    has_control(workbench, ZOOMING) || return nothing
    before = workbench.view.zoom
    factor == 1 || (workbench.to_scroll = Point(0, 0))
    zoom!(workbench.view, factor, at)
    workbench.view.zoom > before && achieve!(workbench, ZOOMED)
    return nothing
end

# As much as two notches of the wheel.
const BUTTON_ZOOM = wheel_zoom(Point(0, 2))

zoom_action_at(workbench::Workbench, at::Point) =
    has_control(workbench, ZOOMING) ? zoom_action_at(workbench.view, at) : nothing

function act!(workbench::Workbench, action::ZoomAction)
    has_control(workbench, ZOOMING) || return nothing
    middle_of_board = middle_of(board(workbench.view))
    if action == SHOW_ALL
        fit!(workbench.view)
    else
        zoom!(workbench, action == ZOOM_IN ? BUTTON_ZOOM : 1 / BUTTON_ZOOM, middle_of_board)
    end
    return nothing
end
