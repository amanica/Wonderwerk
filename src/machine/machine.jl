"What happened that can be heard."
@enum Sound KNOCK CHIME CLACK

"Parts, sorted by kind. `Layout(parts)` copies them."
struct Layout
    floors::Vector{Floor}
    balls::Vector{Ball}
    ramps::Vector{Ramp}
    seesaws::Vector{Seesaw}
    baskets::Vector{Basket}
end

Layout(parts::AbstractVector{<:Part}) = Layout(
    Floor[p for p in parts if p isa Floor],
    Ball[copy(p) for p in parts if p isa Ball],
    Ramp[copy(p) for p in parts if p isa Ramp],
    Seesaw[copy(p) for p in parts if p isa Seesaw],
    Basket[p for p in parts if p isa Basket],
)

Base.copy(l::Layout) =
    Layout(copy(l.floors), copy.(l.balls), copy.(l.ramps), copy.(l.seesaws), copy(l.baskets))

"A contraption: the parts and where they are now."
mutable struct Machine{W<:World}
    world::W
    parts::Layout
    ball_bodies::Vector{Int}
    seesaw_bodies::Vector{Int}
    # The step in which each ball and each seesaw last moved.
    balls_moved::Vector{Int}
    seesaws_moved::Vector{Int}
    elapsed::Float64
    steps::Int
    solved::Bool
    sounds::Vector{Sound}
end

"    Machine(parts)\n\nBuild a machine from copies of `parts`."
Machine(parts::AbstractVector{<:Part}) = Machine(Layout(parts), ChipmunkWorld())

# Takes over `parts` and moves them along.
function Machine(parts::Layout, world::World)
    for floor in parts.floors
        # Surfaces are thick, so the line lies half a thickness below the visible top.
        y = floor.height - THICKNESS / 2
        add_surface!(world, Point(-FLOOR_REACH, y), Point(FLOOR_REACH, y))
    end
    for ramp in parts.ramps
        add_surface!(world, ends(ramp)...)
    end
    for basket in parts.baskets, (from, to) in sides(basket)
        add_surface!(world, from, to)
    end
    ball_bodies = Int[add_ball!(world, middle(b), b.angle, b.radius) for b in parts.balls]
    seesaw_bodies = Int[add_plank!(world, middle(s), s.angle, s.length) for s in parts.seesaws]
    return Machine(
        world,
        parts,
        ball_bodies,
        seesaw_bodies,
        zeros(Int, length(ball_bodies)),
        zeros(Int, length(seesaw_bodies)),
        0.0,
        0,
        false,
        Sound[],
    )
end

const FLOOR_REACH = 10_000.0
# A change of speed within one step that is clearly a hit and not gravity.
const KNOCK_SPEED = 90.0
# A seesaw that reaches its stop slower than this, in radians per second, makes no sound.
const CLACK_SPEED = 0.5
# The engine lets a plank go a little less or more far than its stop.
const CLACK_TILT = PLANK_TILT - 0.01

hits_stop(before::Float64, after::Float64) =
    abs(before) < CLACK_TILT <= abs(after) && abs(after - before) > CLACK_SPEED * STEP

# Slower than this, in pixels per second, counts as standing still.
const STILL_SPEED = 3.0
# Longer than a ball hangs in the air when it is let go or turns back.
const STILL_STEPS = round(Int, 0.5 / STEP)

has_moved(from::Point, to::Point) = distance(from, to) > STILL_SPEED * STEP

is_ball_still(machine::Machine, index::Int) =
    machine.steps - machine.balls_moved[index] >= STILL_STEPS
# Also takes half a second when there is no seesaw.
are_seesaws_still(machine::Machine) =
    machine.steps >= STILL_STEPS &&
    all(moved -> machine.steps - moved >= STILL_STEPS, machine.seesaws_moved)

"    is_at_rest(machine)\n\nWhether nothing has moved for half a second."
is_at_rest(machine::Machine) =
    are_seesaws_still(machine) &&
    all(index -> is_ball_still(machine, index), eachindex(machine.parts.balls))

"    advance!(machine, seconds)\n\nLet `machine` run for `seconds`."
function advance!(machine::Machine, seconds::Real)
    machine.elapsed += seconds
    # The margin keeps rounding from losing a step.
    due = floor(Int, machine.elapsed / STEP + 1e-6)
    while machine.steps < due
        step!(machine)
    end
    return nothing
end

function step!(machine::Machine)
    world = machine.world
    before = Point[velocity(world, body) for body in machine.ball_bodies]
    step!(world)
    machine.steps += 1
    for (index, ball) in enumerate(machine.parts.balls)
        old = middle(ball)
        follow!(ball, world, machine.ball_bodies[index])
        has_moved(old, middle(ball)) && (machine.balls_moved[index] = machine.steps)
    end
    for (index, seesaw) in enumerate(machine.parts.seesaws)
        old, old_angle = last(ends(seesaw)), seesaw.angle
        follow!(seesaw, world, machine.seesaw_bodies[index])
        has_moved(old, last(ends(seesaw))) && (machine.seesaws_moved[index] = machine.steps)
        hits_stop(old_angle, seesaw.angle) && push!(machine.sounds, CLACK)
    end
    for (body, old) in zip(machine.ball_bodies, before)
        distance(velocity(world, body), old) > KNOCK_SPEED && push!(machine.sounds, KNOCK)
    end
    if !machine.solved && any(holds(b, ball) for b in machine.parts.baskets, ball in machine.parts.balls)
        machine.solved = true
        push!(machine.sounds, CHIME)
    end
    return nothing
end

function follow!(part::Part, world::World, body::Int)
    at = position(world, body)
    part.x, part.y, part.angle = at.x, at.y, angle(world, body)
    return nothing
end

"    balls(machine)\n\nThe balls in `machine`, where they are now."
balls(machine::Machine) = machine.parts.balls

"    seesaws(machine)\n\nThe seesaws in `machine`, as they are now."
seesaws(machine::Machine) = machine.parts.seesaws

"    is_solved(machine)\n\nWhether a ball has been in a basket."
is_solved(machine::Machine) = machine.solved

"    take_sounds!(machine)\n\nThe sounds made since the last call."
function take_sounds!(machine::Machine)
    sounds = copy(machine.sounds)
    empty!(machine.sounds)
    return sounds
end
