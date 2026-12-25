"What happened that can be heard."
# DISK is made by the game rather than a machine: saving or loading a layout.
@enum Sound KNOCK CHIME CLACK CRUMBLE POP DISK

"Parts, sorted by kind. `Layout(parts)` copies them."
struct Layout
    floors::Vector{Floor}
    balls::Vector{Ball}
    ramps::Vector{Ramp}
    seesaws::Vector{Seesaw}
    bricks::Vector{Brick}
    baskets::Vector{Basket}
    balloons::Vector{Balloon}
    openings::Vector{Opening}
    spikes::Vector{Spikes}
    props::Vector{Prop}
end

Layout(parts::AbstractVector{<:Part}) = Layout(
    Floor[p for p in parts if p isa Floor],
    Ball[copy(p) for p in parts if p isa Ball],
    Ramp[copy(p) for p in parts if p isa Ramp],
    Seesaw[copy(p) for p in parts if p isa Seesaw],
    Brick[copy(p) for p in parts if p isa Brick],
    Basket[p for p in parts if p isa Basket],
    Balloon[copy(p) for p in parts if p isa Balloon],
    Opening[p for p in parts if p isa Opening],
    Spikes[p for p in parts if p isa Spikes],
    Prop[p for p in parts if p isa Prop],
)

Base.copy(l::Layout) = Layout(
    copy(l.floors),
    copy.(l.balls),
    copy.(l.ramps),
    copy.(l.seesaws),
    copy.(l.bricks),
    copy(l.baskets),
    copy.(l.balloons),
    copy(l.openings),
    copy(l.spikes),
    copy(l.props),
)

"A contraption: the parts and where they are now."
mutable struct Machine{W<:World}
    world::W
    parts::Layout
    ball_bodies::Vector{Int}
    seesaw_bodies::Vector{Int}
    brick_bodies::Vector{Int}
    # Which brick of the original parts each whole brick is, and from how high it falls.
    brick_numbers::Vector{Int}
    fell_from::Vector{Float64}
    rubble::Vector{Rubble}
    rubble_bodies::Vector{Int}
    # The step in which each ball, seesaw, brick and piece of rubble last moved.
    balls_moved::Vector{Int}
    seesaws_moved::Vector{Int}
    bricks_moved::Vector{Int}
    rubble_moved::Vector{Int}
    elapsed::Float64
    steps::Int
    solved::Bool
    sounds::Vector{Sound}
    # Where the crown of the bonus goal is, and whether something touched it before the goal was reached.
    crown::Union{Nothing,Point}
    has_touched_crown::Bool
    is_crown_for_bricks::Bool
    crown_size::Float64
    # How many bricks there were, and how many had broken when the goal was reached.
    bricks_at_start::Int
    broken_bricks::Int
    balloon_bodies::Vector{Int}
    balloons_moved::Vector{Int}
    popped::Int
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
        add_surface!(world, ends(ramp)..., is_hard(ramp.material))
    end
    for basket in parts.baskets, (from, to) in sides(basket)
        add_surface!(world, from, to)
    end
    for spikes in parts.spikes
        from, to = spike_points(spikes)
        add_surface!(world, from + SPIKES_MIDDLE, to + SPIKES_MIDDLE)
    end
    for prop in parts.props
        prop.is_solid || continue
        # Surfaces are thick, so the lines lie half a thickness inside the picture's edges.
        inset = min(THICKNESS / 2, prop.width / 2, prop.height / 2)
        sides = corners(Prop(prop.x, prop.y + inset, prop.width - 2inset, prop.height - 2inset, prop.picture, true, prop.angle))
        for k in 1:4
            add_surface!(world, sides[k], sides[mod1(k + 1, 4)], false)
        end
    end
    balloon_bodies = Int[add_balloon!(world, middle(b), b.radius) for b in parts.balloons]
    ball_bodies = Int[add_ball!(world, middle(b), b.angle, b.radius) for b in parts.balls]
    seesaw_bodies = Int[add_plank!(world, middle(s), s.angle, s.length) for s in parts.seesaws]
    brick_bodies = Int[
        (b.is_wedge ? add_wedge! : add_brick!)(world, middle(b), b.angle, b.length, BRICK_HEIGHT, BRICK_GRIP) for
        b in parts.bricks
    ]
    return Machine(
        world,
        parts,
        ball_bodies,
        seesaw_bodies,
        brick_bodies,
        collect(eachindex(brick_bodies)),
        Float64[b.y for b in parts.bricks],
        Rubble[],
        Int[],
        zeros(Int, length(ball_bodies)),
        zeros(Int, length(seesaw_bodies)),
        zeros(Int, length(brick_bodies)),
        Int[],
        0.0,
        0,
        false,
        Sound[],
        nothing,
        false,
        false,
        CROWN_SIZE,
        length(brick_bodies),
        0,
        balloon_bodies,
        zeros(Int, length(balloon_bodies)),
        0,
    )
end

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
is_brick_still(machine::Machine, index::Int) =
    machine.steps - machine.bricks_moved[index] >= STILL_STEPS
are_bricks_still(machine::Machine) =
    all(index -> is_brick_still(machine, index), eachindex(machine.parts.bricks))
is_rubble_still(machine::Machine, index::Int) =
    machine.steps - machine.rubble_moved[index] >= STILL_STEPS
# Also takes half a second when there is no seesaw.
are_seesaws_still(machine::Machine) =
    machine.steps >= STILL_STEPS &&
    all(moved -> machine.steps - moved >= STILL_STEPS, machine.seesaws_moved)

"    is_at_rest(machine)\n\nWhether nothing has moved for half a second."
is_at_rest(machine::Machine) =
    are_seesaws_still(machine) &&
    all(moved -> machine.steps - moved >= STILL_STEPS, machine.balloons_moved) &&
    all(index -> is_ball_still(machine, index), eachindex(machine.parts.balls)) &&
    are_bricks_still(machine) &&
    all(index -> is_rubble_still(machine, index), eachindex(machine.rubble))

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
    loose = vcat(machine.ball_bodies, machine.brick_bodies)
    before = Point[velocity(world, body) for body in loose]
    lift_balloons!(machine)
    step!(world)
    machine.steps += 1
    follow_balloons!(machine)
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
    for (index, brick) in enumerate(machine.parts.bricks)
        old, old_end = middle(brick), last(ends(brick))
        follow!(brick, world, machine.brick_bodies[index])
        moved = has_moved(old, middle(brick)) || has_moved(old_end, last(ends(brick)))
        moved && (machine.bricks_moved[index] = machine.steps)
    end
    for (index, piece) in enumerate(machine.rubble)
        old = middle(piece)
        follow!(piece, world, machine.rubble_bodies[index])
        has_moved(old, middle(piece)) && (machine.rubble_moved[index] = machine.steps)
    end
    for (body, old) in zip(loose, before)
        distance(velocity(world, body), old) > KNOCK_SPEED && push!(machine.sounds, KNOCK)
    end
    break_bricks!(machine, before[(length(machine.ball_bodies) + 1):end])
    if !machine.solved
        machine.has_touched_crown |= is_touching_crown(machine)
        machine.broken_bricks = machine.bricks_at_start - length(machine.brick_numbers)
    end
    if !machine.solved && (is_in_basket(machine) || is_through_opening(machine))
        machine.solved = true
        push!(machine.sounds, CHIME)
    end
    return nothing
end

function is_touching_crown(machine::Machine)
    crown = machine.crown
    crown === nothing && return false
    mark = crown_outline(crown, machine.crown_size)
    touches(part) = way_out(only(outlines(part)), mark) !== nothing
    # Usually a brick could simply be dropped onto it.
    machine.is_crown_for_bricks && return any(touches, machine.parts.bricks)
    return any(touches, machine.parts.balls) || any(touches, machine.parts.balloons)
end

is_in_basket(machine::Machine) =
    any(holds(b, ball) for b in machine.parts.baskets, ball in machine.parts.balls)
is_through_opening(machine::Machine) =
    any(is_through(o, middle(b)) for o in machine.parts.openings, b in machine.parts.balloons)

# A balloon rises more than gravity pulls it down, and the air slows it to a steady speed.
const BALLOON_LIFT = 2 * GRAVITY
const BALLOON_DRAG = 2.5
# A brick on top squeezes a balloon three times as hard; a plank it rises into does not at all.
const BALLOON_STRENGTH = 150_000.0
# Only a brick falling from far above hits a balloon this hard from one side.
const BALLOON_HIT_STRENGTH = 400_000.0
# How far past an opening a balloon is out of sight.
const FLOWN_AWAY = 60.0

function lift_balloons!(machine::Machine)
    world = machine.world
    for body in machine.balloon_bodies
        by = Point(0, BALLOON_LIFT) - BALLOON_DRAG * velocity(world, body)
        accelerate!(world, body, by)
    end
    return nothing
end

function follow_balloons!(machine::Machine)
    balloons = machine.parts.balloons
    for index in reverse(eachindex(balloons))
        balloon, body = balloons[index], machine.balloon_bodies[index]
        old = middle(balloon)
        at = position(machine.world, body)
        balloon.x, balloon.y = at.x, at.y
        has_moved(old, at) && (machine.balloons_moved[index] = machine.steps)
        push = pushed(machine.world, body)
        is_crushed = push.squeeze > BALLOON_STRENGTH || push.push > BALLOON_HIT_STRENGTH
        is_popped = is_crushed || any(spikes -> pops(spikes, balloon), machine.parts.spikes)
        # Through an opening it flies away, out of the world.
        is_gone = any(o -> is_through(o, at - Point(0, FLOWN_AWAY)), machine.parts.openings)
        (is_popped || is_gone) || continue
        is_gone && !machine.solved && (machine.solved = true; push!(machine.sounds, CHIME))
        remove_balloon!(machine.world, body)
        deleteat!(balloons, index)
        deleteat!(machine.balloon_bodies, index)
        deleteat!(machine.balloons_moved, index)
        is_popped && (machine.popped += 1; push!(machine.sounds, POP))
    end
    return nothing
end

# A brick that falls further than this, in pixels, breaks when it lands on something hard.
const BREAKING_FALL = 300.0
# The same when all the force comes to one place halfway along the brick.
const BREAKING_FALL_ON_EDGE = 150.0
# Small enough to pour through an opening that stops a whole brick.
const PIECE_ROWS = 3
const PIECE_SIZE = BRICK_HEIGHT / PIECE_ROWS
const BRICK_GRIP = 0.8
# Lets rubble pour instead of getting stuck.
const RUBBLE_GRIP = 0.2
# How fast pieces fly apart, per second, for each pixel from the middle of the brick.
const SCATTER = 2.0
# Anything but gravity changes the speed of a brick by more than this in a step.
const TOUCH_SPEED = 1.0

# `before` holds the velocity of each brick before the last step.
function break_bricks!(machine::Machine, before::Vector{Point})
    fall_by_gravity = Point(0, -GRAVITY * STEP)
    for index in reverse(eachindex(machine.parts.bricks))
        height = machine.parts.bricks[index].y
        now = velocity(machine.world, machine.brick_bodies[index])
        is_touched = distance(now, before[index] + fall_by_gravity) > TOUCH_SPEED
        if is_touched && breaks(machine, index, machine.fell_from[index] - height)
            break_brick!(machine, index)
        else
            highest = is_touched ? height : max(height, machine.fell_from[index])
            machine.fell_from[index] = highest
        end
    end
    return nothing
end

function breaks(machine::Machine, index::Int, fall::Float64)
    fall > BREAKING_FALL_ON_EDGE || return false
    touched = contacts(machine.world, machine.brick_bodies[index])
    any(contact -> contact.is_hard, touched) || return false
    return fall > BREAKING_FALL || is_hit_halfway(machine.parts.bricks[index], touched)
end

# Whether everything that the brick touches is at the middle third of its length.
function is_hit_halfway(brick::Brick, touched::Vector{Contact})
    from_middle(contact) = abs(dot(contact.at - middle(brick), direction(brick.angle)))
    return all(contact -> from_middle(contact) < brick.length / 6, touched)
end

function break_brick!(machine::Machine, index::Int)
    world, brick, body = machine.world, machine.parts.bricks[index], machine.brick_bodies[index]
    speed = velocity(world, body)
    remove_brick!(world, body)
    for list in (machine.brick_bodies, machine.brick_numbers, machine.bricks_moved)
        deleteat!(list, index)
    end
    deleteat!(machine.parts.bricks, index)
    deleteat!(machine.fell_from, index)
    along = direction(brick.angle)
    up = Point(-along.y, along.x)
    # They fill the brick exactly, so that none starts inside something else.
    columns = round(Int, brick.length / PIECE_SIZE)
    for column in 1:columns, row in 1:PIECE_ROWS
        from_left, from_bottom = (column - 0.5) * PIECE_SIZE, (row - 0.5) * PIECE_SIZE
        # Of a wedge, only the pieces wholly under its slope.
        slope = BRICK_HEIGHT / (columns * PIECE_SIZE)
        brick.is_wedge && from_bottom + PIECE_SIZE / 2 > (from_left - PIECE_SIZE / 2) * slope + 1e-9 && continue
        off = (from_left - columns * PIECE_SIZE / 2) * along + (from_bottom - BRICK_HEIGHT / 2) * up
        at = middle(brick) + off
        piece = add_brick!(world, at, brick.angle, PIECE_SIZE, PIECE_SIZE, RUBBLE_GRIP)
        set_velocity!(world, piece, speed + SCATTER * off)
        push!(machine.rubble, Rubble(at.x, at.y, brick.angle, PIECE_SIZE))
        push!(machine.rubble_bodies, piece)
        push!(machine.rubble_moved, machine.steps)
    end
    push!(machine.sounds, CRUMBLE)
    return nothing
end

function follow!(part::Part, world::World, body::Int)
    at = position(world, body)
    part.x, part.y, part.angle = at.x, at.y, angle(world, body)
    return nothing
end

"    balls(machine)\n\nThe balls in `machine`, where they are now."
balls(machine::Machine) = machine.parts.balls

"    balloons(machine)\n\nThe balloons that have not popped."
balloons(machine::Machine) = machine.parts.balloons

"    popped(machine)\n\nHow many balloons popped."
popped(machine::Machine) = machine.popped

"    seesaws(machine)\n\nThe seesaws in `machine`, as they are now."
seesaws(machine::Machine) = machine.parts.seesaws

"    bricks(machine)\n\nThe bricks in `machine` that are whole, where they are now."
bricks(machine::Machine) = machine.parts.bricks

"    rubble(machine)\n\nThe pieces of the bricks that broke, where they are now."
rubble(machine::Machine) = machine.rubble

"    is_solved(machine)\n\nWhether a ball has been in a basket, or a balloon through an opening."
is_solved(machine::Machine) = machine.solved

"    take_sounds!(machine)\n\nThe sounds made since the last call."
function take_sounds!(machine::Machine)
    sounds = copy(machine.sounds)
    empty!(machine.sounds)
    return sounds
end
