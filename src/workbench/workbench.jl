"The plank whose end is being dragged. `grip` is how far the mouse is from that end, along the plank."
struct Stretch
    named::Named
    is_right::Bool
    grip::Float64
end

# What the view can be moved with, and the slider for the speed.
@enum ViewTool NO_TOOL MAP MAP_EDGE UP_BAR ACROSS_BAR EMPTY_SPACE SLIDER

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
const QUIET = 1.0
const PICKING_UP = 1.0
const LONG_QUIET = QUIET + PICKING_UP

"Where the player arranges parts, runs the machine and puts everything back."
mutable struct Workbench
    quest::Quest
    view::View
    placed::Vector{Named}
    inventory::Vector{Named}
    machine::Union{Nothing,Machine{ChipmunkWorld}}
    is_paused::Bool
    held::Union{Nothing,Named}
    grip::Point
    # Where the held part was before it was grabbed.
    origin::Point
    # The part with the round buttons: the one under the mouse, or else the selected one.
    pointed::Union{Nothing,Named}
    selected::Union{Nothing,Named}
    # Where on the screen the board was pressed, until the mouse really moves.
    press::Union{Nothing,Point}
    stretch::Union{Nothing,Stretch}
    # How many boxes of the inventory are scrolled out of sight at the top.
    skipped_boxes::Int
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
end

Workbench(quest::Quest) = Workbench(
    quest,
    View(quest.world, USUAL_WIDTH, USUAL_HEIGHT),
    copy.(quest.movable),
    copy.(quest.inventory),
    nothing,
    false,
    nothing,
    Point(0, 0),
    Point(0, 0),
    nothing,
    nothing,
    nothing,
    nothing,
    0,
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
has_control(workbench::Workbench, control::Control) = control in workbench.quest.controls
is_running(workbench::Workbench) = workbench.machine !== nothing
is_paused(workbench::Workbench) = workbench.is_paused

"    is_finished(workbench)\n\nWhether everything has stopped. A ball that has left the world does not count."
function is_finished(workbench::Workbench)
    machine = workbench.machine
    machine === nothing && return false
    width = workbench.quest.world.x
    has_left(ball) = ball.x < -ball.radius || ball.x > width + ball.radius
    return are_seesaws_still(machine) && all(
        index -> is_ball_still(machine, index) || has_left(machine.parts.balls[index]),
        eachindex(machine.parts.balls),
    )
end

"Whether the machine is moving, so that the play button pauses it."
can_pause(workbench::Workbench) =
    is_running(workbench) && !is_paused(workbench) && !is_finished(workbench)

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

# A placed part as the player sees it: while running, the copy in the machine.
function shown_part(workbench::Workbench, named::Named)
    machine = workbench.machine
    machine === nothing && return named.part
    return shown_part(machine.parts, workbench, named, named.part)
end
shown_part(shown::Layout, workbench::Workbench, named::Named, ::Ball) =
    shown.balls[length(workbench.quest.fixed.balls) + rank(workbench, named, Ball)]
shown_part(shown::Layout, workbench::Workbench, named::Named, ::Ramp) =
    shown.ramps[length(workbench.quest.fixed.ramps) + rank(workbench, named, Ramp)]
shown_part(shown::Layout, workbench::Workbench, named::Named, ::Seesaw) =
    shown.seesaws[length(workbench.quest.fixed.seesaws) + rank(workbench, named, Seesaw)]

# How many placed parts of this kind there are, up to and including `named`.
function rank(workbench::Workbench, named::Named, ::Type{T}) where {T<:Part}
    found = 0
    for other in workbench.placed
        other.part isa T && (found += 1)
        other === named && break
    end
    return found
end
