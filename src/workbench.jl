"A rectangle on the screen."
struct Area
    x::Float64
    y::Float64
    width::Float64
    height::Float64
end

middle_of(area::Area) = Point(area.x + area.width / 2, area.y + area.height / 2)
contains(area::Area, p::Point) =
    area.x <= p.x <= area.x + area.width && area.y <= p.y <= area.y + area.height

"Where the machine is built. The panel is to the right of it, the hints are below it."
const BOARD = Area(0, 0, 900, 600)
const PLAY_BUTTON = Area(916, 176, 88, 44)
const RESET_BUTTON = Area(1016, 176, 88, 44)
const QUESTS_BUTTON = Area(916, 232, 188, 36)
const NEXT_BUTTON = Area(916, 280, 188, 36)
inventory_slot(index::Int) = Area(916, 356 + 68 * (index - 1), 188, 60)

const TURN_STEP = deg2rad(7.5)

@enum PartAction TURN_ANTICLOCKWISE PUT_BACK TURN_CLOCKWISE

"A round button next to the part under the mouse."
struct ActionSpot
    action::PartAction
    at::Point
end
const SPOT_RADIUS = 16.0

"Where the player arranges parts, runs the machine and puts everything back."
mutable struct Workbench
    quest::Quest
    placed::Vector{Named}
    inventory::Vector{Named}
    machine::Union{Nothing,Machine{ChipmunkWorld}}
    is_paused::Bool
    held::Union{Nothing,Named}
    grip::Point
    pointed::Union{Nothing,Named}
    progress::Vector{Progress}
end

Workbench(quest::Quest) = Workbench(
    quest, copy.(quest.movable), copy.(quest.inventory), nothing, false, nothing, Point(0, 0), nothing, Progress[]
)

# Without a quest, every part that can move may be moved.
Workbench(parts::AbstractVector{<:Part}) = Workbench(
    Quest(
        "",
        "";
        fixed=Part[p for p in parts if !(p isa Movable)],
        movable=["" => p for p in parts if p isa Movable],
    ),
)

inventory(workbench::Workbench) = workbench.inventory
is_running(workbench::Workbench) = workbench.machine !== nothing
is_paused(workbench::Workbench) = workbench.is_paused

"    visible_parts(workbench)\n\nThe moving parts while running, otherwise the parts as arranged. Fixed parts come first."
function visible_parts(workbench::Workbench)
    machine = workbench.machine
    machine === nothing || return machine.parts
    fixed = workbench.quest.fixed
    parts = Layout(
        fixed.floors, copy(fixed.balls), copy(fixed.ramps), copy(fixed.seesaws), fixed.baskets
    )
    for named in workbench.placed
        add!(parts, named.part)
    end
    return parts
end

add!(parts::Layout, ball::Ball) = push!(parts.balls, ball)
add!(parts::Layout, ramp::Ramp) = push!(parts.ramps, ramp)
add!(parts::Layout, seesaw::Seesaw) = push!(parts.seesaws, seesaw)

# --- Running ---

"    start!(workbench)\n\nRun the machine, or let it continue after a pause."
function start!(workbench::Workbench)
    release!(workbench)
    workbench.pointed = nothing
    workbench.is_paused = false
    is_running(workbench) ||
        (workbench.machine = Machine(copy(visible_parts(workbench)), ChipmunkWorld()))
    achieve!(workbench, STARTED)
    return nothing
end

function pause!(workbench::Workbench)
    workbench.is_paused = is_running(workbench)
    return nothing
end

"    stop!(workbench)\n\nStop the machine and put everything back where it was arranged."
function stop!(workbench::Workbench)
    is_running(workbench) && achieve!(workbench, RESET)
    workbench.machine = nothing
    workbench.is_paused = false
    return nothing
end

play_or_pause!(workbench::Workbench) =
    is_running(workbench) && !is_paused(workbench) ? pause!(workbench) : start!(workbench)

function advance!(workbench::Workbench, seconds::Real)
    machine = workbench.machine
    machine === nothing || workbench.is_paused || advance!(machine, seconds)
    return nothing
end

function is_solved(workbench::Workbench)
    machine = workbench.machine
    return machine !== nothing && is_solved(machine)
end

function take_sounds!(workbench::Workbench)
    machine = workbench.machine
    return machine === nothing ? Sound[] : take_sounds!(machine)
end

# --- Arranging. These do nothing while the machine runs. ---

touches(ball::Ball, at::Point) = distance(middle(ball), at) < ball.radius + 4

function touches(plank::Union{Ramp,Seesaw}, at::Point)
    along = direction(plank.angle)
    reach = clamp(dot(at - middle(plank), along), -plank.length / 2, plank.length / 2)
    return distance(at, middle(plank) + reach * along) < THICKNESS
end

# The part that was placed last lies on top.
function part_at(workbench::Workbench, at::Point)
    is_running(workbench) && return nothing
    index = findlast(named -> touches(named.part, at), workbench.placed)
    return index === nothing ? nothing : workbench.placed[index]
end

function place!(part::Movable, at::Point)
    part.x, part.y = at.x, at.y
    return nothing
end

"    grab!(workbench, at)\n\nTake hold of the movable part at `at`, if there is one."
function grab!(workbench::Workbench, at::Point)
    named = part_at(workbench, at)
    named === nothing && return nothing
    workbench.held = named
    workbench.pointed = nothing
    workbench.grip = middle(named.part) - at
    return nothing
end

"    take!(workbench, index, at)\n\nTake a part from the inventory and hold it at `at`."
function Base.take!(workbench::Workbench, index::Int, at::Point)
    is_running(workbench) && return nothing
    index in eachindex(workbench.inventory) || return nothing
    named = popat!(workbench.inventory, index)
    place!(named.part, at)
    push!(workbench.placed, named)
    workbench.held = named
    workbench.pointed = nothing
    workbench.grip = Point(0, 0)
    achieve!(workbench, TAKEN)
    return nothing
end

function drag!(workbench::Workbench, to::Point)
    held = workbench.held
    held === nothing && return nothing
    place = to + workbench.grip
    place == middle(held.part) && return nothing
    place!(held.part, place)
    achieve!(workbench, MOVED)
    return nothing
end

"    release!(workbench)\n\nLet go of the held part. Outside the board it goes back in the inventory."
function release!(workbench::Workbench)
    held = workbench.held
    held === nothing && return nothing
    contains(BOARD, middle(held.part)) ? (workbench.held = nothing) : put_back!(workbench)
    return nothing
end

"    put_back!(workbench)\n\nPut the held part, or else the part under the mouse, in the inventory."
function put_back!(workbench::Workbench)
    named = workbench.held === nothing ? workbench.pointed : workbench.held
    (named === nothing || is_running(workbench)) && return nothing
    filter!(other -> other !== named, workbench.placed)
    push!(workbench.inventory, named)
    workbench.held = nothing
    workbench.pointed = nothing
    return nothing
end

"    turn!(workbench, at, turns)\n\nTurn the movable ramp at `at`; clockwise when `turns` is positive."
function turn!(workbench::Workbench, at::Point, turns::Int)
    named = part_at(workbench, at)
    named === nothing || turn!(workbench, named, turns)
    return nothing
end

function turn!(workbench::Workbench, named::Named, turns::Int)
    part = named.part
    part isa Ramp || return nothing
    part.angle += turns * TURN_STEP
    achieve!(workbench, TURNED)
    return nothing
end

# --- What the mouse points at ---

"    action_spots(workbench)\n\nThe round buttons of the part under the mouse."
function action_spots(workbench::Workbench)
    named = workbench.pointed
    (named === nothing || is_running(workbench)) && return ActionSpot[]
    center = middle(named.part)
    # Above the part, unless it is too close to the top.
    side = center.y > 100 ? -1 : 1
    put_back = ActionSpot(PUT_BACK, center + Point(0, side * 62))
    named.part isa Ramp || return [put_back]
    return [
        ActionSpot(TURN_ANTICLOCKWISE, center + Point(-52, side * 50)),
        put_back,
        ActionSpot(TURN_CLOCKWISE, center + Point(52, side * 50)),
    ]
end

function spot_at(workbench::Workbench, at::Point)
    for spot in action_spots(workbench)
        distance(spot.at, at) <= SPOT_RADIUS && return spot
    end
    return nothing
end

# The buttons stay while the mouse is near the part, so that it can get to them.
const REACH_OF_SPOTS = 95.0

"    hover!(workbench, at)\n\nTell the workbench where the mouse is."
function hover!(workbench::Workbench, at::Point)
    if is_running(workbench) || workbench.held !== nothing
        workbench.pointed = nothing
        return nothing
    end
    spot_at(workbench, at) === nothing || return nothing
    named = part_at(workbench, at)
    pointed = workbench.pointed
    if named !== nothing
        workbench.pointed = named
    elseif pointed !== nothing && distance(middle(pointed.part), at) > REACH_OF_SPOTS
        workbench.pointed = nothing
    end
    return nothing
end

function act!(workbench::Workbench, action::PartAction)
    named = workbench.pointed
    named === nothing && return nothing
    action == PUT_BACK ? put_back!(workbench) :
    turn!(workbench, named, action == TURN_CLOCKWISE ? 1 : -1)
    return nothing
end

"    click!(workbench, at)\n\nPress the mouse button at `at`: use a button, take a part or grab one."
function click!(workbench::Workbench, at::Point)
    hover!(workbench, at)
    spot = spot_at(workbench, at)
    if spot !== nothing
        act!(workbench, spot.action)
    elseif contains(PLAY_BUTTON, at)
        play_or_pause!(workbench)
    elseif contains(RESET_BUTTON, at)
        stop!(workbench)
    else
        for index in eachindex(workbench.inventory)
            contains(inventory_slot(index), at) && return take!(workbench, index, at)
        end
        grab!(workbench, at)
    end
    return nothing
end

is_fixed_at(workbench::Workbench, at::Point) =
    any(part -> touches(part, at), workbench.quest.fixed.balls) ||
    any(part -> touches(part, at), workbench.quest.fixed.ramps) ||
    any(part -> touches(part, at), workbench.quest.fixed.seesaws)

"    tooltip(workbench, at)\n\nA short explanation of what is at `at`, or nothing to say."
function tooltip(workbench::Workbench, at::Point)
    if contains(PLAY_BUTTON, at)
        return is_running(workbench) && !is_paused(workbench) ? "Pause (SPACE)" : "Play (SPACE)"
    end
    contains(RESET_BUTTON, at) && return "Put everything back (R)"
    spot = spot_at(workbench, at)
    if spot !== nothing
        spot.action == PUT_BACK && return "To the inventory (X)"
        return spot.action == TURN_CLOCKWISE ? "Turn clockwise (E)" : "Turn anticlockwise (Q)"
    end
    is_running(workbench) && return ""
    part_at(workbench, at) === nothing || return ""
    return is_fixed_at(workbench, at) ? "Fixed in place" : ""
end

# --- Hints ---

function achieve!(workbench::Workbench, progress::Progress)
    progress in workbench.progress || push!(workbench.progress, progress)
    return nothing
end

"    hint(workbench)\n\nThe first advice that the player has not followed yet. None once the quest is solved."
function hint(workbench::Workbench)
    is_solved(workbench) && return ""
    for hint in workbench.quest.hints
        hint.until in workbench.progress || return hint.text
    end
    return ""
end
