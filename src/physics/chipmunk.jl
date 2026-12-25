# Chipmunk behind the physics interface.

const Pointer = Ptr{Cvoid}

mutable struct ChipmunkWorld <: World
    space::Pointer
    bodies::Vector{Pointer}
    shapes::Vector{Pointer}
    joints::Vector{Pointer}
    # The shape of each block, by body number.
    blocks::Dict{Int,Pointer}
end

function ChipmunkWorld()
    space = @ccall libchipmunk.cpSpaceNew()::Pointer
    @ccall libchipmunk.cpSpaceSetGravity(space::Pointer, Point(0, -GRAVITY)::Point)::Cvoid
    world = ChipmunkWorld(space, Pointer[], Pointer[], Pointer[], Dict{Int,Pointer}())
    finalizer(free!, world)
    return world
end

function free!(world::ChipmunkWorld)
    # The space touches its bodies while closing, so it goes first.
    @ccall libchipmunk.cpSpaceFree(world.space::Pointer)::Cvoid
    for joint in world.joints
        @ccall libchipmunk.cpConstraintFree(joint::Pointer)::Cvoid
    end
    for shape in world.shapes
        @ccall libchipmunk.cpShapeFree(shape::Pointer)::Cvoid
    end
    for body in world.bodies
        @ccall libchipmunk.cpBodyFree(body::Pointer)::Cvoid
    end
    return nothing
end

ground(world::ChipmunkWorld) =
    @ccall libchipmunk.cpSpaceGetStaticBody(world.space::Pointer)::Pointer

function add_shape!(world::ChipmunkWorld, shape::Pointer, friction, bounce)
    @ccall libchipmunk.cpShapeSetFriction(shape::Pointer, friction::Cdouble)::Cvoid
    @ccall libchipmunk.cpShapeSetElasticity(shape::Pointer, bounce::Cdouble)::Cvoid
    @ccall libchipmunk.cpSpaceAddShape(world.space::Pointer, shape::Pointer)::Pointer
    push!(world.shapes, shape)
    return nothing
end

# The center of gravity, from the body's own place, comes before the place, which would move otherwise.
function add_body!(world::ChipmunkWorld, at::Point, angle, mass, moment, gravity_center::Point=Point(0, 0))
    body = @ccall libchipmunk.cpBodyNew(mass::Cdouble, moment::Cdouble)::Pointer
    @ccall libchipmunk.cpBodySetCenterOfGravity(body::Pointer, gravity_center::Point)::Cvoid
    @ccall libchipmunk.cpBodySetPosition(body::Pointer, at::Point)::Cvoid
    @ccall libchipmunk.cpBodySetAngle(body::Pointer, angle::Cdouble)::Cvoid
    @ccall libchipmunk.cpSpaceAddBody(world.space::Pointer, body::Pointer)::Pointer
    push!(world.bodies, body)
    return body
end

function add_joint!(world::ChipmunkWorld, joint::Pointer)
    @ccall libchipmunk.cpSpaceAddConstraint(world.space::Pointer, joint::Pointer)::Pointer
    push!(world.joints, joint)
    return nothing
end

function add_surface!(world::ChipmunkWorld, from::Point, to::Point, is_hard::Bool=true)
    shape = @ccall libchipmunk.cpSegmentShapeNew(
        ground(world)::Pointer, from::Point, to::Point, (THICKNESS / 2)::Cdouble
    )::Pointer
    add_shape!(world, shape, 0.8, 0.4)
    set_hard!(shape, is_hard)
    return nothing
end

function add_ball!(world::ChipmunkWorld, at::Point, angle::Real, radius::Real)
    mass = radius^2 / 100
    moment = @ccall libchipmunk.cpMomentForCircle(
        mass::Cdouble, 0.0::Cdouble, radius::Cdouble, Point(0, 0)::Point
    )::Cdouble
    body = add_body!(world, at, angle, mass, moment)
    shape = @ccall libchipmunk.cpCircleShapeNew(
        body::Pointer, radius::Cdouble, Point(0, 0)::Point
    )::Pointer
    add_shape!(world, shape, 0.7, 0.4)
    add_brake!(world, body, ROLLING_RESISTANCE * mass * GRAVITY * radius)
    return length(world.bodies)
end

# Chipmunk has no rolling resistance or stiff hinges, so a brake on the spin does it. For a ball it
# also works in the air, which hardly shows.
function add_brake!(world::ChipmunkWorld, body::Pointer, torque)
    brake = @ccall libchipmunk.cpSimpleMotorNew(
        ground(world)::Pointer, body::Pointer, 0.0::Cdouble
    )::Pointer
    @ccall libchipmunk.cpConstraintSetMaxForce(brake::Pointer, torque::Cdouble)::Cvoid
    add_joint!(world, brake)
    return nothing
end

function add_plank!(world::ChipmunkWorld, at::Point, angle::Real, length::Real)
    mass = 1.0
    moment = @ccall libchipmunk.cpMomentForBox(
        mass::Cdouble, length::Cdouble, THICKNESS::Cdouble
    )::Cdouble
    body = add_body!(world, at, angle, mass, moment)
    shape = @ccall libchipmunk.cpBoxShapeNew(
        body::Pointer, length::Cdouble, THICKNESS::Cdouble, 0.0::Cdouble
    )::Pointer
    add_shape!(world, shape, 0.8, 0.2)
    pivot = @ccall libchipmunk.cpPivotJointNew(
        ground(world)::Pointer, body::Pointer, at::Point
    )::Pointer
    add_joint!(world, pivot)
    stop = @ccall libchipmunk.cpRotaryLimitJointNew(
        ground(world)::Pointer, body::Pointer, (-PLANK_TILT)::Cdouble, PLANK_TILT::Cdouble
    )::Pointer
    add_joint!(world, stop)
    add_brake!(world, body, HINGE_FRICTION)
    return lastindex(world.bodies)
end

function add_brick!(
    world::ChipmunkWorld, at::Point, angle::Real, width::Real, height::Real, grip::Real
)
    # As heavy for its size as a ball.
    mass = width * height / (100 * pi)
    moment = @ccall libchipmunk.cpMomentForBox(
        mass::Cdouble, width::Cdouble, height::Cdouble
    )::Cdouble
    body = add_body!(world, at, angle, mass, moment)
    shape = @ccall libchipmunk.cpBoxShapeNew(
        body::Pointer, width::Cdouble, height::Cdouble, 0.0::Cdouble
    )::Pointer
    add_shape!(world, shape, grip, 0.1)
    set_hard!(shape, true)
    world.blocks[length(world.bodies)] = shape
    return length(world.bodies)
end

function add_wedge!(
    world::ChipmunkWorld, at::Point, angle::Real, width::Real, height::Real, grip::Real
)
    mass = width * height / 2 / (100 * pi)
    corners = [Point(-width / 2, -height / 2), Point(width / 2, -height / 2), Point(width / 2, height / 2)]
    gravity_center = Point(width / 6, -height / 6)
    moment = GC.@preserve corners @ccall libchipmunk.cpMomentForPoly(
        mass::Cdouble, 3::Cint, pointer(corners)::Ptr{Point}, Point(-width / 6, height / 6)::Point, 0.0::Cdouble
    )::Cdouble
    body = add_body!(world, at, angle, mass, moment, gravity_center)
    shape = GC.@preserve corners @ccall libchipmunk.cpPolyShapeNewRaw(
        body::Pointer, 3::Cint, pointer(corners)::Ptr{Point}, 0.0::Cdouble
    )::Pointer
    add_shape!(world, shape, grip, 0.1)
    set_hard!(shape, true)
    world.blocks[length(world.bodies)] = shape
    return length(world.bodies)
end

# Light, so that it hardly pushes what it rises against.
function add_balloon!(world::ChipmunkWorld, at::Point, radius::Real)
    mass = radius^2 / 400
    moment = @ccall libchipmunk.cpMomentForCircle(
        mass::Cdouble, 0.0::Cdouble, radius::Cdouble, Point(0, 0)::Point
    )::Cdouble
    body = add_body!(world, at, 0.0, mass, moment)
    shape = @ccall libchipmunk.cpCircleShapeNew(
        body::Pointer, radius::Cdouble, Point(0, 0)::Point
    )::Pointer
    add_shape!(world, shape, 0.3, 0.2)
    world.blocks[length(world.bodies)] = shape
    return length(world.bodies)
end

remove_balloon!(world::ChipmunkWorld, body::Int) = remove_brick!(world, body)

function accelerate!(world::ChipmunkWorld, body::Int, by::Point)
    pointer = world.bodies[body]
    mass = @ccall libchipmunk.cpBodyGetMass(pointer::Pointer)::Cdouble
    at = @ccall libchipmunk.cpBodyGetPosition(pointer::Pointer)::Point
    # At a world point, because a force at a local point turns with the body.
    @ccall libchipmunk.cpBodyApplyForceAtWorldPoint(pointer::Pointer, (mass * by)::Point, at::Point)::Cvoid
    return nothing
end

# Both stay in the lists, because memory is only freed together with the world.
function remove_brick!(world::ChipmunkWorld, body::Int)
    shape = pop!(world.blocks, body)
    @ccall libchipmunk.cpSpaceRemoveShape(world.space::Pointer, shape::Pointer)::Cvoid
    @ccall libchipmunk.cpSpaceRemoveBody(world.space::Pointer, world.bodies[body]::Pointer)::Cvoid
    return nothing
end

set_velocity!(world::ChipmunkWorld, body::Int, velocity::Point) =
    @ccall libchipmunk.cpBodySetVelocity(world.bodies[body]::Pointer, velocity::Point)::Cvoid

step!(world::ChipmunkWorld) =
    @ccall libchipmunk.cpSpaceStep(world.space::Pointer, STEP::Cdouble)::Cvoid

position(world::ChipmunkWorld, body::Int) =
    @ccall libchipmunk.cpBodyGetPosition(world.bodies[body]::Pointer)::Point
angle(world::ChipmunkWorld, body::Int) =
    @ccall libchipmunk.cpBodyGetAngle(world.bodies[body]::Pointer)::Cdouble
velocity(world::ChipmunkWorld, body::Int) =
    @ccall libchipmunk.cpBodyGetVelocity(world.bodies[body]::Pointer)::Point

# Chipmunk keeps a number with each shape, meant for what kind of thing it is.
const SOFT = 0
const HARD = 1

set_hard!(shape::Pointer, is_hard::Bool) = @ccall libchipmunk.cpShapeSetCollisionType(
    shape::Pointer, (is_hard ? HARD : SOFT)::Csize_t
)::Cvoid
is_hard(shape::Pointer) =
    (@ccall libchipmunk.cpShapeGetCollisionType(shape::Pointer)::Csize_t) == HARD

function note_contacts(::Pointer, arbiter::Pointer, list::Pointer)
    found = unsafe_pointer_to_objref(list)::Vector{Contact}
    own, other = Ref{Pointer}(), Ref{Pointer}()
    @ccall libchipmunk.cpArbiterGetShapes(
        arbiter::Pointer, own::Ref{Pointer}, other::Ref{Pointer}
    )::Cvoid
    for index in 0:((@ccall libchipmunk.cpArbiterGetCount(arbiter::Pointer)::Cint) - 1)
        at = @ccall libchipmunk.cpArbiterGetPointA(arbiter::Pointer, index::Cint)::Point
        push!(found, Contact(at, is_hard(other[])))
    end
    return nothing
end

# Adds up how hard each push is, and where all of them together push.
function add_push(::Pointer, arbiter::Pointer, total::Ptr{Float64})
    push = @ccall libchipmunk.cpArbiterTotalImpulse(arbiter::Pointer)::Point
    unsafe_store!(total, unsafe_load(total, 1) + hypot(push.x, push.y), 1)
    unsafe_store!(total, unsafe_load(total, 2) + push.x, 2)
    unsafe_store!(total, unsafe_load(total, 3) + push.y, 3)
    return nothing
end

function pushed(world::ChipmunkWorld, body::Int)
    total = [0.0, 0.0, 0.0]
    add = @cfunction(add_push, Cvoid, (Pointer, Pointer, Ptr{Float64}))
    GC.@preserve total @ccall libchipmunk.cpBodyEachArbiter(
        world.bodies[body]::Pointer, add::Pointer, pointer(total)::Ptr{Float64}
    )::Cvoid
    mass = @ccall libchipmunk.cpBodyGetMass(world.bodies[body]::Pointer)::Cdouble
    all, together = total[1] / STEP / mass, hypot(total[2], total[3]) / STEP / mass
    return (push=all, squeeze=(all - together) / 2)
end

function contacts(world::ChipmunkWorld, body::Int)
    found = Contact[]
    note = @cfunction(note_contacts, Cvoid, (Pointer, Pointer, Pointer))
    GC.@preserve found @ccall libchipmunk.cpBodyEachArbiter(
        world.bodies[body]::Pointer, note::Pointer, pointer_from_objref(found)::Pointer
    )::Cvoid
    return found
end
