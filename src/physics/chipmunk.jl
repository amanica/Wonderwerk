# Chipmunk behind the physics interface.

const Pointer = Ptr{Cvoid}

mutable struct ChipmunkWorld <: World
    space::Pointer
    bodies::Vector{Pointer}
    shapes::Vector{Pointer}
    joints::Vector{Pointer}
end

function ChipmunkWorld()
    space = @ccall libchipmunk.cpSpaceNew()::Pointer
    @ccall libchipmunk.cpSpaceSetGravity(space::Pointer, Point(0, -GRAVITY)::Point)::Cvoid
    world = ChipmunkWorld(space, Pointer[], Pointer[], Pointer[])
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

function add_body!(world::ChipmunkWorld, at::Point, angle, mass, moment)
    body = @ccall libchipmunk.cpBodyNew(mass::Cdouble, moment::Cdouble)::Pointer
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

function add_surface!(world::ChipmunkWorld, from::Point, to::Point)
    shape = @ccall libchipmunk.cpSegmentShapeNew(
        ground(world)::Pointer, from::Point, to::Point, (THICKNESS / 2)::Cdouble
    )::Pointer
    add_shape!(world, shape, 0.8, 0.4)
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

step!(world::ChipmunkWorld) =
    @ccall libchipmunk.cpSpaceStep(world.space::Pointer, STEP::Cdouble)::Cvoid

position(world::ChipmunkWorld, body::Int) =
    @ccall libchipmunk.cpBodyGetPosition(world.bodies[body]::Pointer)::Point
angle(world::ChipmunkWorld, body::Int) =
    @ccall libchipmunk.cpBodyGetAngle(world.bodies[body]::Pointer)::Cdouble
velocity(world::ChipmunkWorld, body::Int) =
    @ccall libchipmunk.cpBodyGetVelocity(world.bodies[body]::Pointer)::Point
