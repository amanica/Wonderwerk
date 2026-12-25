# Changing a part rewinds the machine first; selecting one does not.
# Positions are in the world.

const TURN_STEP = deg2rad(7.5)
# Large, because a brick is mostly wanted flat or upright.
const BRICK_TURN = deg2rad(45)
# The most clicks a seesaw can start from level; it cannot tip further than PLANK_TILT.
const SEESAW_TURNS = floor(Int, PLANK_TILT / TURN_STEP)

touches(ball::Ball, at::Point) = distance(middle(ball), at) < ball.radius + 4

function touches(plank::Union{Ramp,Seesaw}, at::Point)
    along = direction(plank.angle)
    reach = clamp(dot(at - middle(plank), along), -plank.length / 2, plank.length / 2)
    return distance(at, middle(plank) + reach * along) < THICKNESS
end

"    is_near_inside(corners, at, margin)\n\nWhether `at` is within `margin` of the inside of the anticlockwise `corners`."
function is_near_inside(corners::Vector{Point}, at::Point, margin::Float64)
    for k in eachindex(corners)
        side = corners[mod1(k + 1, length(corners))] - corners[k]
        outward = 1 / distance(side, Point(0, 0)) * Point(side.y, -side.x)
        dot(at - corners[k], outward) < margin || return false
    end
    return true
end

function touches(brick::Brick, at::Point)
    brick.is_wedge && return is_near_inside(brick_corners(brick), at, 4.0)
    along = direction(brick.angle)
    off = at - middle(brick)
    return abs(dot(off, along)) < brick.length / 2 + 4 &&
           abs(dot(off, Point(-along.y, along.x))) < BRICK_HEIGHT / 2 + 4
end

# The part that was placed last lies on top.
function part_at(workbench::Workbench, at::Point)
    is_here(named) = !is_broken(workbench, named) && touches(shown_part(workbench, named), at)
    index = findlast(is_here, workbench.placed)
    return index === nothing ? nothing : workbench.placed[index]
end

function place!(part::Movable, at::Point)
    part.x, part.y = at.x, at.y
    return nothing
end

# How far on the screen a finger or a mouse may slip during a tap.
const TAP_SLACK = 6.0

# Whether the press is still a tap with the mouse at `at` on the screen.
function is_tap!(workbench::Workbench, at::Point)
    press = workbench.press
    press === nothing && return false
    distance(press, at) <= TAP_SLACK && return true
    workbench.press = nothing
    return false
end

"    grab!(workbench, at)\n\nTake hold of the movable part at `at`, if there is one."
function grab!(workbench::Workbench, at::Point)
    named = part_at(workbench, at)
    named === nothing && return nothing
    workbench.held = named
    workbench.pointed = nothing
    workbench.grip = middle(shown_part(workbench, named)) - at
    workbench.origin = middle(named.part)
    workbench.is_new = false
    workbench.press = to_screen(workbench.view, at)
    return nothing
end

"    take!(workbench, index, at)\n\nTake a part from the inventory and hold it at `at`."
function Base.take!(workbench::Workbench, index::Int, at::Point)
    has_control(workbench, INVENTORY) || return nothing
    index in eachindex(workbench.inventory) || return nothing
    rewind!(workbench)
    named = popat!(workbench.inventory, index)
    place!(named.part, at)
    push!(workbench.placed, named)
    workbench.held = named
    workbench.pointed = nothing
    workbench.press = nothing
    workbench.grip = Point(0, 0)
    workbench.is_new = true
    achieve!(workbench, TAKEN)
    return nothing
end

function drag!(workbench::Workbench, to::Point)
    turning = workbench.turn_drag
    turning === nothing || return drag_turn!(workbench, turning, to_screen(workbench.view, to))
    stretch = workbench.stretch
    stretch === nothing || return stretch_to!(workbench, stretch, to)
    held = workbench.held
    held === nothing && return nothing
    is_tap!(workbench, to_screen(workbench.view, to)) && return nothing
    place = to + workbench.grip
    place == middle(held.part) && return nothing
    rewind!(workbench)
    place!(held.part, place)
    achieve!(workbench, MOVED)
    return nothing
end

# Two taps on the background within this many seconds play from the start.
const DOUBLE_TAP = 0.4

# Selects the tapped part, or nothing after a tap on empty space.
function finish_tap!(workbench::Workbench)
    workbench.press === nothing && return nothing
    workbench.press = nothing
    workbench.held === nothing && workbench.tool == EMPTY_SPACE && return tap_background!(workbench)
    workbench.selected = workbench.held
    workbench.held === nothing || achieve!(workbench, SELECTED)
    workbench.pointed = workbench.held
    workbench.held = nothing
    return nothing
end

# The first tap rewinds, as R does; the second plays.
function tap_background!(workbench::Workbench)
    stop!(workbench)
    workbench.selected = nothing
    workbench.pointed = nothing
    is_double = workbench.since_tap <= DOUBLE_TAP
    workbench.since_tap = is_double ? Inf : 0.0
    is_double && start!(workbench)
    return nothing
end

"    release!(workbench)\n\nLet go of the held part, or select it after a tap. Where there is no room it goes back."
function release!(workbench::Workbench)
    finish_tap!(workbench)
    workbench.stretch = nothing
    workbench.tool = NO_TOOL
    held = workbench.held
    held === nothing && return nothing
    world = workbench.view.world
    contains(Area(0, 0, world.x, world.y), middle(held.part)) || return send_back!(workbench)
    has_stayed = !workbench.is_new && middle(held.part) == workbench.origin
    if !has_stayed && !slide_to_fit!(workbench, held)
        workbench.is_new && return put_back!(workbench)
        place!(held.part, workbench.origin)
    end
    workbench.held = nothing
    return nothing
end

# To the inventory, or to where it came from if the player has no inventory.
function send_back!(workbench::Workbench)
    held = workbench.held
    held === nothing && return nothing
    has_control(workbench, INVENTORY) && return put_back!(workbench)
    place!(held.part, workbench.origin)
    workbench.held = nothing
    return nothing
end

"    drop!(workbench, at)\n\nLet go of the held part with the mouse at `at` on the screen; the panel takes it back."
function drop!(workbench::Workbench, at::Point)
    finish_tap!(workbench)
    workbench.stretch, workbench.turn_drag = nothing, nothing
    workbench.tool = NO_TOOL
    workbench.held === nothing && return nothing
    contains(board(workbench.view), at) ? release!(workbench) : send_back!(workbench)
    return nothing
end

"    put_back!(workbench)\n\nPut the held part, or else the part under the mouse, in the inventory."
function put_back!(workbench::Workbench)
    has_control(workbench, INVENTORY) || return nothing
    named = workbench.held === nothing ? workbench.pointed : workbench.held
    named === nothing && return nothing
    rewind!(workbench)
    filter!(other -> other !== named, workbench.placed)
    push!(workbench.inventory, named)
    workbench.held = nothing
    workbench.press = nothing
    workbench.stretch = nothing
    workbench.pointed = nothing
    workbench.selected === named && (workbench.selected = nothing)
    return nothing
end

"    turn!(workbench, at, turns)\n\nTurn the movable plank at `at`; clockwise when `turns` is positive."
function turn!(workbench::Workbench, at::Point, turns::Int)
    named = part_at(workbench, at)
    named === nothing || turn!(workbench, named, turns)
    return nothing
end

# How far the mouse moves along a held button for one more step: up or right is more.
const BUTTON_DRAG_STEP = 16.0
button_drag_steps(start::Point, at::Point) = round(Int, ((at.x - start.x) - (at.y - start.y)) / BUTTON_DRAG_STEP)
# Like pulling the edge of a wheel: up turns the left button's side clockwise, the right one's anticlockwise.
turn_drag_steps(start::Point, at::Point) = round(Int, (at.y - start.y) / BUTTON_DRAG_STEP)

# One turn at a time, so that a part that cannot turn further stops there.
function drag_turn!(workbench::Workbench, turning::TurnDrag, at::Point)
    named = workbench.pointed
    named === nothing && return nothing
    wanted = 1 + turn_drag_steps(turning.start, at)
    while turning.done != wanted
        way = sign(wanted - turning.done)
        turn!(workbench, named, way * turning.turns) || break
        turning.done += way
    end
    return nothing
end

turned(ball::Ball, turns::Int) = ball.angle
turned(brick::Brick, turns::Int) = brick.angle - turns * BRICK_TURN
turned(ramp::Ramp, turns::Int) = ramp.angle - turns * TURN_STEP
turned(seesaw::Seesaw, turns::Int) =
    clamp(seesaw.angle - turns * TURN_STEP, -SEESAW_TURNS * TURN_STEP, SEESAW_TURNS * TURN_STEP)

"    is_turn_blocked(workbench, named, turns)\n\nWhether turning would run the part into another, so that it has to move aside or cannot turn."
function is_turn_blocked(workbench::Workbench, named::Named, turns::Int)
    part = named.part
    angle = turned(part, turns)
    angle ≈ part.angle && return false
    before, at = part.angle, middle(part)
    part.angle = angle
    # Like turning itself: a brick may rise a little to make room.
    blocked = !(part isa Brick ? slide_to_fit!(workbench, named) : fits(workbench, named))
    part.angle = before
    place!(part, at)
    return blocked
end

# Returns whether the part turned.
function turn!(workbench::Workbench, named::Named, turns::Int)
    has_control(workbench, TURNING) || return false
    part = named.part
    angle = turned(part, turns)
    angle ≈ part.angle && return false
    rewind!(workbench)
    before, part.angle = part.angle, angle
    # Like dropping a part: what turns into another moves out of the way, if there is room nearby.
    if !slide_to_fit!(workbench, named)
        part.angle = before
        return false
    end
    achieve!(workbench, TURNED)
    return true
end
