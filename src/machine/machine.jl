"What happened that can be heard."
@enum Sound KNOCK CHIME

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
    return Machine(world, parts, ball_bodies, seesaw_bodies, 0.0, 0, false, Sound[])
end

const FLOOR_REACH = 10_000.0
# A change of speed within one step that is clearly a hit and not gravity.
const KNOCK_SPEED = 90.0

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
    for (ball, body) in zip(machine.parts.balls, machine.ball_bodies)
        follow!(ball, world, body)
    end
    for (seesaw, body) in zip(machine.parts.seesaws, machine.seesaw_bodies)
        follow!(seesaw, world, body)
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
