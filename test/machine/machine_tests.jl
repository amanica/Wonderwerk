function shouldDropBallOntoFloorAndComeToRest()
    #given
    floor_height = 100
    radius = 18
    machine = Machine([Floor(floor_height), Ball(100, 400, radius)])

    #when
    advance!(machine, 5.0)

    #then
    ball = only(balls(machine))
    @test ball.x ≈ 100 atol = 0.5
    @test ball.y ≈ floor_height + radius atol = 0.5
    return nothing
end

function shouldRollBallDownRamp()
    #given
    machine = Machine([Ramp(230, 380, -0.3, 300), Ball(150, 450, 18)])

    #when
    advance!(machine, 1.5)

    #then
    ball = only(balls(machine))
    @test ball.x > 200
    @test ball.angle < -1
    return nothing
end

function shouldTipSeesawTowardsBall()
    #given
    machine = Machine([Seesaw(300, 300, 0, 240), Ball(380, 400, 18)])

    #when
    advance!(machine, 0.8)

    #then
    seesaw = only(seesaws(machine))
    @test seesaw.angle < -0.1
    @test seesaw.x ≈ 300 atol = 1
    @test seesaw.y ≈ 300 atol = 1
    return nothing
end

function shouldMoveTheSameWayEveryTime()
    #given
    parts = [Ramp(230, 380, -0.3, 300), Seesaw(480, 120, 0, 240), Ball(110, 500, 18)]
    first_run, second_run = Machine(parts), Machine(parts)

    #when
    advance!(first_run, 4.0)
    advance!(second_run, 4.0)

    #then
    place(machine) = (b = only(balls(machine)); (b.x, b.y, b.angle))
    @test place(first_run) == place(second_run)
    return nothing
end

function shouldMoveTheSameWayAtAnyFrameRate()
    #given
    parts = [Ramp(230, 380, -0.3, 300), Ball(110, 500, 18)]
    at_once, per_frame = Machine(parts), Machine(parts)

    #when
    advance!(at_once, 2.0)
    foreach(_ -> advance!(per_frame, 1 / 60), 1:120)

    #then
    @test only(balls(at_once)).x == only(balls(per_frame)).x
    @test only(balls(at_once)).y == only(balls(per_frame)).y
    return nothing
end

function shouldLeaveTheOriginalPartsUntouched()
    #given
    ball = Ball(100, 400, 18)

    #when
    advance!(Machine([Floor(100), ball]), 1.0)

    #then
    @test ball.y == 400
    return nothing
end

# Heights are measured upwards, as in a graph.
function shouldFallTowardsFloorAtZero()
    #given
    machine = Machine([Floor(0), Ball(100, 300, 18)])

    #when
    advance!(machine, 5.0)

    #then
    @test only(balls(machine)).y ≈ 18 atol = 0.5
    return nothing
end

function shouldBeAtRestOnceBallLiesStill()
    #given
    machine = Machine([Floor(0), Ball(100, 300, 18)])

    #when
    advance!(machine, 6.0)

    #then
    @test is_at_rest(machine)
    return nothing
end

# A ball hangs still for a moment when it is let go.
function shouldNotBeAtRestBeforeBallHasFallen()
    #given
    machine = Machine([Floor(0), Ball(100, 300, 18)])

    #then
    @test !is_at_rest(machine)

    #when
    advance!(machine, 0.3)

    #then
    @test !is_at_rest(machine)
    return nothing
end

function shouldClackOnlyWhenSeesawFlipsOntoItsStop()
    #given
    machine = Machine([Seesaw(300, 300, deg2rad(-22.5), 240), Ball(210, 500, 18)])

    #when
    advance!(machine, 0.3)

    #then
    @test !(CLACK in take_sounds!(machine))

    #when
    advance!(machine, 1.0)

    #then
    @test CLACK in take_sounds!(machine)

    #when
    advance!(machine, 5.0)
    take_sounds!(machine)
    advance!(machine, 2.0)

    #then
    @test !(CLACK in take_sounds!(machine))
    return nothing
end

machine_tests = [
    shouldClackOnlyWhenSeesawFlipsOntoItsStop,
    shouldBeAtRestOnceBallLiesStill,
    shouldNotBeAtRestBeforeBallHasFallen,
    shouldFallTowardsFloorAtZero,
    shouldDropBallOntoFloorAndComeToRest,
    shouldRollBallDownRamp,
    shouldTipSeesawTowardsBall,
    shouldMoveTheSameWayEveryTime,
    shouldMoveTheSameWayAtAnyFrameRate,
    shouldLeaveTheOriginalPartsUntouched,
]
