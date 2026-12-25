# Positions are on the screen.

@enum PartAction TURN_ANTICLOCKWISE PUT_BACK TURN_CLOCKWISE

"A round button next to the part under the mouse."
struct ActionSpot
    action::PartAction
    at::Point
end
const SPOT_RADIUS = 16.0
# How far from a round button or a handle a finger may land.
const FINGER_REACH = 28.0

# A finger on a part means that part, not a button next to it.
finger_reaches(workbench::Workbench, at::Point, target::Point) =
    is_finger(workbench) &&
    distance(at, target) <= FINGER_REACH &&
    part_at(workbench, to_world(workbench.view, at)) === nothing

# The index of the place nearest to `at`, if that is within `radius` or within reach of a finger.
function target_at(workbench::Workbench, places::Vector{Point}, at::Point, radius::Float64)
    isempty(places) && return nothing
    nearest = argmin([distance(place, at) for place in places])
    is_hit =
        distance(places[nearest], at) <= radius || finger_reaches(workbench, at, places[nearest])
    return is_hit ? nearest : nothing
end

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
    spots = action_spots(workbench)
    index = target_at(workbench, Point[spot.at for spot in spots], at, SPOT_RADIUS)
    return index === nothing ? nothing : spots[index]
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
    (workbench.stretch === nothing && workbench.tool == NO_TOOL && workbench.turn_drag === nothing) || return nothing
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

# raylib reports a finger as a mouse. A mouse glides to where it is pressed, a finger is suddenly
# there: further away than this within one frame.
const LEAP = 40.0

# Something the player may be about to use, or reading about.
is_pointing_at_something(workbench::Workbench, at::Point) =
    is_clickable(workbench, at) || !isempty(tooltip(workbench, at))

"    sense_finger!(workbench, at, is_down)\n\nTell in every frame where the mouse is, to find out whether it is used and whether it is a finger."
function sense_finger!(workbench::Workbench, at::Point, is_down::Bool)
    mouse = workbench.mouse
    moved = distance(at, mouse.at)
    mouse.has_started &= is_down
    # Playing, changing the speed and the like are no wish to look elsewhere.
    is_on_panel = contains(panel(workbench.view), at)
    # The minimap only shows where things are; the view goes on following the ball.
    is_on_map = workbench.tool in (MAP, MAP_EDGE) || tool_at(workbench, at) in (MAP, MAP_EDGE)
    is_used = is_down ? moved > 0 || !mouse.has_started : moved > 0 && is_pointing_at_something(workbench, at)
    if !is_on_panel && !is_on_map && is_used
        workbench.quiet = 0.0
    end
    # Who moves the mouse is not stuck, even when the view goes on following.
    moved > 0 && (workbench.idle = 0.0)
    if !mouse.is_down
        if moved > LEAP
            mouse.has_leapt = true
        elseif moved > 0 && !is_down
            mouse.has_leapt = false
            mouse.is_finger = false
        end
        if is_down
            mouse.is_finger |= mouse.has_leapt
            mouse.has_leapt = false
        end
    end
    mouse.at = at
    mouse.is_down = is_down
    return nothing
end

is_finger(workbench::Workbench) = workbench.mouse.is_finger

"    click!(workbench, at)\n\nPress the mouse button at `at`: use a button, take a part, or grab one or the empty space."
function click!(workbench::Workbench, at::Point)
    hover!(workbench, at)
    spot = spot_at(workbench, at)
    handle = handle_at(workbench, at)
    pointed = workbench.pointed
    in_panel = to_panel(workbench, at)
    zoom_action = zoom_action_at(workbench, at)
    if zoom_action !== nothing
        press_zoom!(workbench, zoom_action, at)
    elseif tool_at(workbench, at) != NO_TOOL
        grab_tool!(workbench, at)
    elseif spot !== nothing
        act!(workbench, spot.action)
        # Held and dragged up or right it turns further, left or down back.
        spot.action == PUT_BACK || (workbench.turn_drag = TurnDrag(spot.action == TURN_CLOCKWISE ? 1 : -1, at, 1))
    elseif handle !== nothing && pointed !== nothing
        grab_end!(workbench, pointed, handle == 2, to_world(workbench.view, at))
    elseif is_on_slider(workbench, at)
        workbench.tool = SLIDER
        explore!(workbench, at)
    elseif contains(PLAY_BUTTON, in_panel)
        play_or_pause!(workbench)
    elseif contains(RESET_BUTTON, in_panel)
        rewind_or_undo!(workbench)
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
    fixed, place = workbench.puzzle.fixed, to_world(workbench.view, at)
    return any(part -> touches(part, place), fixed.balls) ||
           any(part -> touches(part, place), fixed.ramps) ||
           any(part -> touches(part, place), fixed.seesaws) ||
           any(part -> touches(part, place), fixed.bricks)
end

"    tooltip(workbench, at)\n\nA short explanation of what is at `at`, or nothing to say."
function tooltip(workbench::Workbench, at::Point)
    zoom_action = zoom_action_at(workbench, at)
    zoom_action == ZOOM_OUT && return "Zoom out, or hold and drag (Ctrl + wheel down)"
    zoom_action == SHOW_ALL && return "Show the whole level (Ctrl + 0)"
    zoom_action == ZOOM_IN && return "Zoom in, or hold and drag (Ctrl + wheel up)"
    tool_at(workbench, at) == MAP && return "Click or drag to look there"
    tool_at(workbench, at) == MAP_EDGE && return "Drag to move the map"
    crown = bonus_crown(workbench.puzzle.bonus)
    is_on_crown =
        crown !== nothing &&
        contains(board(workbench.view), at) &&
        distance(to_world(workbench.view, at), crown) < crown_size(workbench.puzzle.bonus) + CROWN_ROOM
    is_on_crown && return "Bonus: $(bonus_goal(workbench.puzzle.bonus))"
    is_on_parts_crown =
        inventory_crown(workbench) !== nothing &&
        has_control(workbench, INVENTORY) &&
        contains(INVENTORY_CROWN, to_panel(workbench, at))
    is_on_parts_crown && return "Bonus: $(bonus_goal(workbench.puzzle.bonus))"
    is_on_broken_crown =
        broken_count(workbench) !== nothing &&
        broken_crown(workbench) !== nothing &&
        contains(BROKEN_CROWN, at)
    is_on_broken_crown && return "Bonus: $(bonus_goal(workbench.puzzle.bonus))"
    in_panel = to_panel(workbench, at)
    if contains(PLAY_BUTTON, in_panel)
        can_pause(workbench) && return "Pause (SPACE)"
        play = is_finished(workbench) ? "Play again" : "Play"
        return "$play (SPACE, or double-click the background)"
    end
    is_on_slider(workbench, at) && return "Drag to make time go faster"
    contains(RESET_BUTTON, in_panel) && return "Rewind, keep my changes (R, or click the background)"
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
    if factor != 1
        workbench.to_scroll = Point(0, 0)
        workbench.quiet = 0.0
    end
    zoom!(workbench.view, factor, at)
    workbench.view.zoom > before && achieve!(workbench, ZOOMED)
    return nothing
end

# As much as a notch of the wheel.
const BUTTON_ZOOM = wheel_zoom(Point(0, 1))

zoom_action_at(workbench::Workbench, at::Point) =
    has_control(workbench, ZOOMING) ? zoom_action_at(workbench.view, at) : nothing

# Held, the plus and minus buttons go on zooming as they are dragged, as the turn buttons go on turning.
function press_zoom!(workbench::Workbench, action::ZoomAction, at::Point)
    act!(workbench, action)
    action == SHOW_ALL && return nothing
    workbench.tool, workbench.tool_grip, workbench.zoom_from = ZOOM_DRAG, at, workbench.view.zoom
    return nothing
end

function drag_zoom!(workbench::Workbench, at::Point)
    view = workbench.view
    steps = ((at.x - workbench.tool_grip.x) - (at.y - workbench.tool_grip.y)) / BUTTON_DRAG_STEP
    wanted = workbench.zoom_from * BUTTON_ZOOM^steps
    zoom!(workbench, wanted / view.zoom, middle_of(board(view)))
    return nothing
end

function act!(workbench::Workbench, action::ZoomAction)
    has_control(workbench, ZOOMING) || return nothing
    middle_of_board = middle_of(board(workbench.view))
    workbench.quiet = 0.0
    if action == SHOW_ALL
        fit!(workbench.view)
    else
        zoom!(workbench, action == ZOOM_IN ? BUTTON_ZOOM : 1 / BUTTON_ZOOM, middle_of_board)
    end
    return nothing
end
