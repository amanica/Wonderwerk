function shouldDropBallOntoFloorAndComeToRest()
    floor_height = 500
    radius = 18
    machine = Machine([Floor(floor_height), Ball(100, 200, radius)])

    advance!(machine, 5.0)

    ball = only(balls(machine))
    @test ball.x ≈ 100 atol = 0.5
    @test ball.y ≈ floor_height - radius atol = 0.5
    return nothing
end

function shouldRollBallDownRamp()
    machine = Machine([Ramp(230, 220, 0.3, 300), Ball(150, 150, 18)])

    advance!(machine, 1.5)

    ball = only(balls(machine))
    @test ball.x > 200
    @test ball.angle > 1
    return nothing
end

function shouldTipSeesawTowardsBall()
    machine = Machine([Seesaw(300, 300, 0, 240), Ball(380, 200, 18)])

    advance!(machine, 0.8)

    seesaw = only(seesaws(machine))
    @test seesaw.angle > 0.1
    @test seesaw.x ≈ 300 atol = 1
    @test seesaw.y ≈ 300 atol = 1
    return nothing
end

function shouldMoveTheSameWayEveryTime()
    runs = map(1:2) do _
        machine = Machine([Ramp(230, 220, 0.3, 300), Seesaw(480, 480, 0, 240), Ball(110, 100, 18)])
        advance!(machine, 4.0)
        ball = only(balls(machine))
        return (ball.x, ball.y, ball.angle)
    end

    @test runs[1] == runs[2]
    return nothing
end

function shouldMoveTheSameWayAtAnyFrameRate()
    parts = [Ramp(230, 220, 0.3, 300), Ball(110, 100, 18)]
    at_once, per_frame = Machine(parts), Machine(parts)

    advance!(at_once, 2.0)
    foreach(_ -> advance!(per_frame, 1 / 60), 1:120)

    @test only(balls(at_once)).x == only(balls(per_frame)).x
    @test only(balls(at_once)).y == only(balls(per_frame)).y
    return nothing
end

function shouldLeaveTheOriginalPartsUntouched()
    ball = Ball(100, 200, 18)

    advance!(Machine([Floor(500), ball]), 1.0)

    @test ball.y == 200
    return nothing
end

machine_tests = [
    shouldDropBallOntoFloorAndComeToRest,
    shouldRollBallDownRamp,
    shouldTipSeesawTowardsBall,
    shouldMoveTheSameWayEveryTime,
    shouldMoveTheSameWayAtAnyFrameRate,
    shouldLeaveTheOriginalPartsUntouched,
]
