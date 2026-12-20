# How far a brick leans from lying flat, in radians, whichever way up it is.
lean(brick) = abs(rem(brick.angle, pi, RoundNearest))

function shouldDropBrickOntoFloorAndComeToRestFlat()
    #given
    machine = Machine([Floor(100), Brick(300, 300, 0)])

    #when
    advance!(machine, 5.0)

    #then
    brick = only(bricks(machine))
    @test brick.x ≈ 300 atol = 1
    @test brick.y ≈ 120 atol = 1
    @test lean(brick) < 0.01
    @test is_at_rest(machine)
    return nothing
end

function shouldToppleBrickThatLandsOnItsCorner()
    #given
    machine = Machine([Floor(100), Brick(300, 300, 0.6)])

    #when
    advance!(machine, 5.0)

    #then
    brick = only(bricks(machine))
    @test lean(brick) < 0.01
    @test brick.y ≈ 120 atol = 1
    return nothing
end

function shouldStandOnEachOther()
    #given
    machine = Machine([Floor(0), Brick(300, 25, 0), Brick(310, 70, 0), Brick(295, 115, 0)])

    #when
    advance!(machine, 10.0)

    #then
    @test [brick.y for brick in bricks(machine)] ≈ [20, 60, 100] atol = 1
    @test maximum(lean, bricks(machine)) < 0.01
    return nothing
end

function shouldNotBeAtRestWhileBrickStillFalls()
    #given
    machine = Machine([Floor(0), Brick(300, 1500, 0)])

    #when
    advance!(machine, 1.0)

    #then
    @test !is_at_rest(machine)
    return nothing
end

function shouldKnockWhenBrickHitsFloor()
    #given
    machine = Machine([Floor(0), Brick(300, 400, 0)])

    #when
    advance!(machine, 2.0)

    #then
    @test KNOCK in take_sounds!(machine)
    return nothing
end

function shouldThrowBallWithBrickOnSeesaw()
    #given
    ball = Ball(405, 85, 12)
    stop = Ramp(425, 77, deg2rad(67.5), 30)
    machine = Machine([Floor(0), Seesaw(300, 110, deg2rad(-22.5), 240), stop, ball, Brick(220, 400, 0)])

    #when
    highest = maximum(1:(3 * 60)) do _
        advance!(machine, 1 / 60)
        only(balls(machine)).y
    end

    #then
    @test highest > 300
    return nothing
end

# Only balls count.
function shouldNotBeSolvedByBrickInBasket()
    #given
    machine = Machine([Floor(0), Basket(300, 12, 130, 70), Brick(300, 200, 0)])

    #when
    advance!(machine, 3.0)

    #then
    @test !is_solved(machine)
    return nothing
end

# A ball that rolls along a shelf with a gap in it; the brick on top has to fill the gap.
function gap_with(stack)
    shelves = [
        Ramp(170, 186, deg2rad(-15), 260), Ramp(329.5, 120, 0, 79), Ramp(595, 117, deg2rad(-2), 210)
    ]
    return Machine([Floor(6); shelves; Basket(780, 12, 130, 70); Ball(80, 256, 18); stack])
end

function shouldRollBallOverStackOfTheRightHeight()
    #given
    upright = Brick(430, 55, pi / 2)
    stacks = [
        [Brick(430, 35, 0), Brick(430, 85, 0)],
        [Brick(430, 35, 0), Brick(430, 85, 0), Brick(430, 135, 0)],
        [upright, Brick(430, 125, 0)],
    ]

    #when
    machines = gap_with.(stacks)
    foreach(machine -> advance!(machine, 12), machines)

    #then
    @test is_solved.(machines) == [false, true, true]
    return nothing
end

function shouldTakeLessRoomWhenShorter()
    #given
    machine = Machine([Floor(0), Brick(300, 60, pi / 2, 40)])

    #when
    advance!(machine, 3.0)

    #then
    @test only(bricks(machine)).y ≈ 20 atol = 1
    return nothing
end

brick_tests = [
    shouldTakeLessRoomWhenShorter,
    shouldDropBrickOntoFloorAndComeToRestFlat,
    shouldToppleBrickThatLandsOnItsCorner,
    shouldStandOnEachOther,
    shouldNotBeAtRestWhileBrickStillFalls,
    shouldKnockWhenBrickHitsFloor,
    shouldThrowBallWithBrickOnSeesaw,
    shouldNotBeSolvedByBrickInBasket,
    shouldRollBallOverStackOfTheRightHeight,
]
