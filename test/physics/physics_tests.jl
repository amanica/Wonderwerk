# Simple scenes with a known outcome, for the engine alone. Another engine has to pass them too.

using Wonderwerk:
    ChipmunkWorld, GRAVITY, PLANK_TILT, ROLLING_RESISTANCE, STEP, THICKNESS,
    add_ball!, add_plank!, add_surface!, angle, direction, distance, dot, position, step!, velocity

new_world() = ChipmunkWorld()

const DOWN = Point(0, -1)
const ACROSS = Point(1, 0)

run!(world, seconds) = foreach(_ -> step!(world), 1:round(Int, seconds / STEP))
depth(world, body) = dot(position(world, body), DOWN)
level_surface!(world, depth) =
    add_surface!(world, depth * DOWN - 1000 * ACROSS, depth * DOWN + 1000 * ACROSS)

# How far below the pivot the end of a plank is that started on the positive side.
end_depth(world, plank) = dot(direction(angle(world, plank)), DOWN)

function shouldFallAsFastAsGravitySays()
    #given
    world = new_world()
    ball = add_ball!(world, Point(0, 0), 0, 18)

    #when
    run!(world, 1.0)

    #then
    @test depth(world, ball) ≈ GRAVITY / 2 rtol = 0.01
    @test dot(velocity(world, ball), DOWN) ≈ GRAVITY rtol = 0.01
    @test position(world, ball).x == 0
    return nothing
end

function shouldFallEquallyFastWhetherBigOrSmall()
    #given
    world = new_world()
    small = add_ball!(world, Point(0, 0), 0, 6)
    big = add_ball!(world, Point(200, 0), 0, 40)

    #when
    run!(world, 1.0)

    #then
    @test depth(world, small) ≈ depth(world, big)
    return nothing
end

function shouldLieStillOnLevelSurface()
    #given
    world = new_world()
    level_surface!(world, 0)
    ball = add_ball!(world, -(18 + THICKNESS / 2) * DOWN, 0, 18)

    #when
    run!(world, 5.0)

    #then
    @test distance(position(world, ball), -(18 + THICKNESS / 2) * DOWN) < 0.5
    @test distance(velocity(world, ball), Point(0, 0)) < 0.5
    return nothing
end

function shouldBounceBackLowerThanItFell()
    #given
    world = new_world()
    level_surface!(world, 400)
    ball = add_ball!(world, Point(0, 0), 0, 18)
    rest = 400 - 18 - THICKNESS / 2

    #when
    speeds = Float64[]
    heights = Float64[]
    for _ in 1:round(Int, 3 / STEP)
        step!(world)
        push!(speeds, dot(velocity(world, ball), DOWN))
        push!(heights, rest - depth(world, ball))
    end

    #then
    hit = findfirst(<(0), speeds)
    @test hit !== nothing
    @test 1 < maximum(heights[hit:end]) < rest / 2
    return nothing
end

function shouldNotFallThroughSurfaceAtHighSpeed()
    #given
    world = new_world()
    level_surface!(world, 3000)
    ball = add_ball!(world, Point(0, 0), 0, 12)

    #when
    run!(world, 5.0)

    #then
    @test depth(world, ball) < 3000
    return nothing
end

# A solid disc that rolls without slipping gets two thirds of the pull along the slope.
function shouldRollDownSlopeAsTheorySays()
    #given
    world = new_world()
    slope = 0.2
    downhill = cos(slope) * ACROSS + sin(slope) * DOWN
    outward = sin(slope) * ACROSS - cos(slope) * DOWN
    add_surface!(world, -100 * downhill, 2000 * downhill)
    start = (18 + THICKNESS / 2) * outward
    ball = add_ball!(world, start, 0, 18)

    #when
    run!(world, 1.0)

    #then
    travelled = dot(position(world, ball) - start, downhill)
    @test travelled ≈ GRAVITY * (sin(slope) - ROLLING_RESISTANCE * cos(slope)) * (2 / 3) / 2 rtol = 0.03
    @test abs(angle(world, ball)) ≈ travelled / 18 rtol = 0.03
    return nothing
end

function shouldRollSlowerAndSlowerOnLevelSurfaceUntilItStops()
    #given
    world = new_world()
    level_surface = 100
    add_surface!(world, Point(0, 0), 250 * ACROSS + level_surface * DOWN)
    add_surface!(world, 250 * ACROSS + level_surface * DOWN, 20_000 * ACROSS + level_surface * DOWN)
    ball = add_ball!(world, Point(20, 30), 0, 18)
    speed() = dot(velocity(world, ball), ACROSS)

    #when
    run!(world, 3.0)
    early = speed()
    run!(world, 2.0)
    later = speed()
    run!(world, 25.0)

    #then
    @test early > 100
    @test later < 0.9 * early
    @test abs(speed()) < 1
    return nothing
end

function shouldKeepBalancedPlankLevel()
    #given
    world = new_world()
    plank = add_plank!(world, Point(0, 0), 0, 240)

    #when
    run!(world, 3.0)

    #then
    @test angle(world, plank) ≈ 0 atol = 1e-6
    @test distance(position(world, plank), Point(0, 0)) < 1e-6
    return nothing
end

# The ball hits one side, rolls off and leaves the plank swinging.
function shouldStopSwingingSoonAfterTheBallHasLeft()
    #given
    world = new_world()
    plank = add_plank!(world, Point(0, 0), 0, 240)
    add_ball!(world, 80 * ACROSS - 200 * DOWN, 0, 18)

    #when
    run!(world, 1.0)
    tilt = abs(angle(world, plank))
    run!(world, 7.0)
    before = angle(world, plank)
    run!(world, 2.0)

    #then
    @test tilt > 0.1
    @test angle(world, plank) ≈ before atol = 0.002
    return nothing
end

# Rests one ball on each side of a level plank; a distance is from the pivot.
function plank_with_balls(left, right)
    world = new_world()
    plank = add_plank!(world, Point(0, 0), 0, 240)
    above(radius) = -(radius + THICKNESS / 2) * DOWN
    add_ball!(world, above(left.radius) - left.distance * ACROSS, 0, left.radius)
    add_ball!(world, above(right.radius) + right.distance * ACROSS, 0, right.radius)
    return world, plank
end

function shouldTipTowardsHeavierBall()
    #given
    world, plank = plank_with_balls((radius=12, distance=80), (radius=30, distance=80))

    #when
    run!(world, 0.3)

    #then
    @test end_depth(world, plank) > 0.05
    return nothing
end

function shouldLiftHeavyBallWithLightBallFurtherOut()
    #given
    world, plank = plank_with_balls((radius=30, distance=30), (radius=24, distance=110))

    #when
    run!(world, 0.3)

    #then
    @test end_depth(world, plank) > 0.05
    return nothing
end

function shouldStopTippingAtTheLimit()
    #given
    world, plank = plank_with_balls((radius=6, distance=20), (radius=30, distance=90))

    #when
    run!(world, 0.8)

    #then
    @test abs(angle(world, plank)) ≈ PLANK_TILT atol = 0.05
    return nothing
end

function shouldPushRestingBallAside()
    #given
    world = new_world()
    level_surface!(world, 400)
    resting = add_ball!(world, (400 - 18 - THICKNESS / 2) * DOWN, 0, 18)
    falling = add_ball!(world, -12 * ACROSS, 0, 18)

    #when
    run!(world, 2.0)

    #then
    @test position(world, resting).x > 5
    @test position(world, falling).x < -12
    @test distance(position(world, resting), position(world, falling)) > 35
    return nothing
end

physics_tests = [
    shouldFallAsFastAsGravitySays,
    shouldFallEquallyFastWhetherBigOrSmall,
    shouldLieStillOnLevelSurface,
    shouldBounceBackLowerThanItFell,
    shouldNotFallThroughSurfaceAtHighSpeed,
    shouldRollDownSlopeAsTheorySays,
    shouldRollSlowerAndSlowerOnLevelSurfaceUntilItStops,
    shouldKeepBalancedPlankLevel,
    shouldStopSwingingSoonAfterTheBallHasLeft,
    shouldTipTowardsHeavierBall,
    shouldLiftHeavyBallWithLightBallFurtherOut,
    shouldStopTippingAtTheLimit,
    shouldPushRestingBallAside,
]
