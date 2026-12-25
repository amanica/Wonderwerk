"The plank whose end is being dragged. `grip` is how far the mouse is from that end, along the plank."
struct Stretch
    named::Named
    is_right::Bool
    grip::Float64
end

# What the view can be moved with, and the slider for the speed.
@enum ViewTool NO_TOOL MAP MAP_EDGE UP_BAR ACROSS_BAR EMPTY_SPACE SLIDER ZOOM_DRAG

"The mouse as it was in the last frame, and whether it is a finger."
mutable struct Mouse
    at::Point
    is_down::Bool
    has_leapt::Bool
    is_finger::Bool
    # Whether the button went down to play, and is still down.
    has_started::Bool
end
Mouse() = Mouse(Point(0, 0), false, false, false, false)

# The seconds without input before the view follows again, and those in which it picks up speed.
const QUIET = 0.5
const PICKING_UP = 1.0
const LONG_QUIET = QUIET + PICKING_UP

"A turn button that the mouse pressed and still holds: which way it turns, where, and how often it has."
mutable struct TurnDrag
    turns::Int
    start::Point
    done::Int
end

"Where the player arranges parts, runs the machine and puts everything back."
mutable struct Workbench
    puzzle::Puzzle
    view::View
    placed::Vector{Named}
    inventory::Vector{Named}
    machine::Union{Nothing,Machine{ChipmunkWorld}}
    is_paused::Bool
    held::Union{Nothing,Named}
    grip::Point
    # Where the held part was before it was grabbed.
    origin::Point
    # Whether it comes from the inventory.
    is_new::Bool
    # The part with the round buttons: the one under the mouse, or else the selected one.
    pointed::Union{Nothing,Named}
    selected::Union{Nothing,Named}
    # Where on the screen the board was pressed, until the mouse really moves.
    press::Union{Nothing,Point}
    stretch::Union{Nothing,Stretch}
    # What the mouse holds until it is released, and where that is compared to the mouse.
    tool::ViewTool
    tool_grip::Point
    # How many seconds the player has done nothing. After a while the view goes along with a ball.
    quiet::Float64
    # Which ball that is, and how fast the view moves.
    followed::Int
    glide::Point
    # How fast the glide changes.
    push::Point
    # How far the view still has to go after the wheel was turned.
    to_scroll::Point
    progress::Vector{Progress}
    mouse::Mouse
    speed::Int
    # How many seconds the player has needed no hint, and how many hints were passed over since.
    idle::Float64
    skipped_hints::Int
    # What was built before starting over, while nothing has changed since.
    before_start_over::Union{Nothing,Tuple{Vector{Named},Vector{Named}}}
    # Seconds since the background was last tapped.
    since_tap::Float64
    turn_drag::Union{Nothing,TurnDrag}
    # Where the mouse rests near the edge of the board, and for how many seconds.
    edge_rest::Union{Nothing,Point}
    edge_seconds::Float64
    # The zoom when a zoom button was pressed, which dragging it goes on from.
    zoom_from::Float64
end

Workbench(puzzle::Puzzle) = Workbench(
    puzzle,
    View(puzzle.world, USUAL_WIDTH, USUAL_HEIGHT),
    copy.(puzzle.movable),
    copy.(puzzle.inventory),
    nothing,
    false,
    nothing,
    Point(0, 0),
    Point(0, 0),
    false,
    nothing,
    nothing,
    nothing,
    nothing,
    NO_TOOL,
    Point(0, 0),
    LONG_QUIET,
    0,
    Point(0, 0),
    Point(0, 0),
    Point(0, 0),
    Progress[],
    Mouse(),
    1,
    0,
    0,
    nothing,
    Inf,
    nothing,
    nothing,
    0.0,
    1.0,
)

# Without a puzzle, every part that can move may be moved.
Workbench(parts::AbstractVector{<:Part}) = Workbench(
    Puzzle(
        "",
        "";
        fixed=Part[p for p in parts if !(p isa Movable)],
        movable=["" => p for p in parts if p isa Movable],
    ),
)

inventory(workbench::Workbench) = workbench.inventory
has_control(workbench::Workbench, control::Control) = control in workbench.puzzle.controls
is_running(workbench::Workbench) = workbench.machine !== nothing
is_paused(workbench::Workbench) = workbench.is_paused

"    is_finished(workbench)\n\nWhether everything has stopped. What has left the world does not count."
function is_finished(workbench::Workbench)
    machine = workbench.machine
    machine === nothing && return false
    width = workbench.puzzle.world.x
    has_left(x, reach) = x < -reach || x > width + reach
    balls, bricks, pieces = machine.parts.balls, machine.parts.bricks, machine.rubble
    # A balloon that flew away or popped is gone from the list.
    return are_seesaws_still(machine) &&
           all(moved -> machine.steps - moved >= STILL_STEPS, machine.balloons_moved) &&
           all(
               k -> is_ball_still(machine, k) || has_left(balls[k].x, balls[k].radius),
               eachindex(balls),
           ) &&
           all(
               k -> is_brick_still(machine, k) || has_left(bricks[k].x, BRICK_WIDTH),
               eachindex(bricks),
           ) &&
           all(
               k -> is_rubble_still(machine, k) || has_left(pieces[k].x, pieces[k].size),
               eachindex(pieces),
           )
end

"Whether the machine is moving, so that the play button pauses it."
can_pause(workbench::Workbench) =
    is_running(workbench) && !is_paused(workbench) && !is_finished(workbench)

"    visible_parts(workbench)\n\nThe moving parts while running, otherwise the parts as arranged. Fixed parts come first."
function visible_parts(workbench::Workbench)
    machine = workbench.machine
    machine === nothing || return machine.parts
    fixed = workbench.puzzle.fixed
    parts = Layout(
        fixed.floors,
        copy(fixed.balls),
        copy(fixed.ramps),
        copy(fixed.seesaws),
        copy(fixed.bricks),
        fixed.baskets,
        copy.(fixed.balloons),
        fixed.openings,
        fixed.spikes,
        fixed.props,
    )
    for named in workbench.placed
        add!(parts, named.part)
    end
    return parts
end

add!(parts::Layout, ball::Ball) = push!(parts.balls, ball)
add!(parts::Layout, ramp::Ramp) = push!(parts.ramps, ramp)
add!(parts::Layout, seesaw::Seesaw) = push!(parts.seesaws, seesaw)
add!(parts::Layout, brick::Brick) = push!(parts.bricks, brick)

# A placed part as the player sees it: while running, the copy in the machine.
function shown_part(workbench::Workbench, named::Named)
    machine = workbench.machine
    machine === nothing && return named.part
    return shown_part(machine.parts, workbench, named, named.part)
end
shown_part(shown::Layout, workbench::Workbench, named::Named, ::Ball) =
    shown.balls[length(workbench.puzzle.fixed.balls) + rank(workbench, named, Ball)]
shown_part(shown::Layout, workbench::Workbench, named::Named, ::Ramp) =
    shown.ramps[length(workbench.puzzle.fixed.ramps) + rank(workbench, named, Ramp)]
shown_part(shown::Layout, workbench::Workbench, named::Named, ::Seesaw) =
    shown.seesaws[length(workbench.puzzle.fixed.seesaws) + rank(workbench, named, Seesaw)]
function shown_part(shown::Layout, workbench::Workbench, named::Named, ::Brick)
    index = whole_brick(workbench, named)
    return index === nothing ? named.part : shown.bricks[index]
end

# Where a placed brick is among the whole ones in the machine, or nothing if it broke.
function whole_brick(workbench::Workbench, named::Named)
    machine = workbench.machine
    machine === nothing && return nothing
    number = length(workbench.puzzle.fixed.bricks) + rank(workbench, named, Brick)
    return findfirst(==(number), machine.brick_numbers)
end

is_broken(workbench::Workbench, named::Named) =
    is_running(workbench) && named.part isa Brick && whole_brick(workbench, named) === nothing

"    rubble(workbench)\n\nThe pieces of broken bricks; none while arranging."
function rubble(workbench::Workbench)
    machine = workbench.machine
    return machine === nothing ? Rubble[] : rubble(machine)
end

# How many placed parts of this kind there are, up to and including `named`.
function rank(workbench::Workbench, named::Named, ::Type{T}) where {T<:Part}
    found = 0
    for other in workbench.placed
        other.part isa T && (found += 1)
        other === named && break
    end
    return found
end
