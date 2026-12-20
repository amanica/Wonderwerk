# Falls `height` before it touches the floor.
brick_above_floor(height) = [Floor(0), Brick(300, 20 + height, 0)]

function shouldBreakBrickThatFallsTooFar()
    for (height, breaks) in ((150, false), (250, false), (350, true), (1000, true))
        #given
        machine = Machine(brick_above_floor(height))

        #when
        advance!(machine, 4.0)

        #then
        @test (height => isempty(bricks(machine))) == (height => breaks)
        @test (height => !isempty(rubble(machine))) == (height => breaks)
    end
    return nothing
end

function shouldOnlyBreakWhenItLands()
    #given
    machine = Machine(brick_above_floor(1000))

    #when
    advance!(machine, 1.0)

    #then
    @test length(bricks(machine)) == 1
    @test isempty(rubble(machine))
    return nothing
end

function shouldLeaveLowHeapOfRubbleThatComesToRest()
    #given
    machine = Machine(brick_above_floor(500))

    #when
    advance!(machine, 8.0)

    #then
    pieces = rubble(machine)
    @test length(pieces) >= 4
    @test all(piece -> 0 < piece.y < 40, pieces)
    @test all(piece -> abs(piece.x - 300) < 150, pieces)
    @test is_at_rest(machine)
    return nothing
end

function shouldCrumbleOnceWhenBrickBreaks()
    #given
    machine = Machine(brick_above_floor(500))

    #when
    advance!(machine, 5.0)

    #then
    @test count(==(CRUMBLE), take_sounds!(machine)) == 1
    return nothing
end

# Two drops that are each low enough.
function shouldNotAddUpFallsWithALandingBetween()
    #given
    slope = Ramp(300, 250, deg2rad(-35), 160)
    machine = Machine([Floor(0), slope, Brick(300, 450, 0)])

    #when
    advance!(machine, 6.0)

    #then
    @test length(bricks(machine)) == 1
    @test only(bricks(machine)).y < 60
    return nothing
end

function shouldMakeBrokenBrickWholeAgainAfterRewinding()
    #given
    workbench = Workbench(brick_above_floor(500))
    start!(workbench)
    advance!(workbench, 4.0)
    @test isempty(visible_parts(workbench).bricks)

    #when
    stop!(workbench)

    #then
    brick = only(visible_parts(workbench).bricks)
    @test (brick.x, brick.y) == (300, 520)
    return nothing
end

# Taking hold of it rewinds, and puts it where it was whole.
function shouldStillMoveTheOtherBrickWhenOneIsBroken()
    #given
    workbench = Workbench([Floor(0), Brick(300, 520, 0), Brick(600, 20, 0)])
    start!(workbench)
    advance!(workbench, 4.0)
    @test length(visible_parts(workbench).bricks) == 1

    #when
    grab!(workbench, Point(600, 20))
    drag!(workbench, Point(700, 20))
    release!(workbench)

    #then
    @test [brick.x for brick in visible_parts(workbench).bricks] ≈ [300, 700] atol = 1
    return nothing
end

# An upright steel plank. Its top is round and narrow, so all the force comes to one place.
const POST_TOP = 206
post(x; material=STEEL) = Ramp(x, 100, pi / 2, 200, material)
falls_on(posts, height) = Machine([Floor(0); posts; Brick(300, POST_TOP + 20 + height, 0)])

function shouldBreakFromLowerWhenHitHalfwayBelow()
    for (height, breaks) in ((100, false), (200, true))
        #given
        machine = falls_on([post(305)], height)

        #when
        advance!(machine, 3.0)

        #then
        @test (height => isempty(bricks(machine))) == (height => breaks)
    end
    return nothing
end

# Near an end it just tips over, and on two posts the force is shared.
function shouldNotBreakSoonerWhenHitElsewhere()
    for posts in ([post(335)], [post(268), post(332)])
        #given
        machine = falls_on(posts, 200)

        #when
        advance!(machine, 3.0)

        #then
        @test length(bricks(machine)) == 1
    end
    return nothing
end

# Whether a brick that falls 400 onto the middle of `support` breaks.
function breaks_on(support, top)
    machine = Machine([Floor(0), support, Brick(300, top + 20 + 400, 0)])
    advance!(machine, 4.0)
    return !isempty(rubble(machine))
end

function shouldBreakOnHardThings()
    @test breaks_on(Ramp(300, 100, 0, 300, STEEL), 106)
    @test breaks_on(Brick(300, 20, 0), 40)
    @test breaks_on(Basket(300, 12, 130, 70), 18)
    return nothing
end

# Wood gives way a little, and so does a ball.
function shouldNotBreakOnElasticThings()
    @test !breaks_on(Ramp(300, 100, 0, 300, WOOD), 106)
    @test !breaks_on(Seesaw(300, 100, 0, 240), 106)
    @test !breaks_on(Ball(300, 18, 18), 36)
    return nothing
end

function shouldNotBreakOnTheEdgeOfWood()
    #given
    machine = falls_on([post(305; material=WOOD)], 200)

    #when
    advance!(machine, 3.0)

    #then
    @test length(bricks(machine)) == 1
    return nothing
end

# Only the one that falls is hit hard enough.
function shouldLeaveTheBrickBelowWhole()
    #given
    machine = Machine([Floor(0), Brick(300, 20, 0), Brick(300, 460, 0)])

    #when
    advance!(machine, 4.0)

    #then
    @test length(bricks(machine)) == 1
    return nothing
end

function shouldLeaveLessRubbleOfShorterBrick()
    #given
    pieces(brick) = (machine = Machine([Floor(0), brick]); advance!(machine, 4.0); length(rubble(machine)))

    #then
    @test pieces(Brick(300, 600, 0, 40)) == pieces(Brick(300, 600, 0)) / 2
    return nothing
end

rubble_tests = [
    shouldLeaveLessRubbleOfShorterBrick,
    shouldBreakOnHardThings,
    shouldNotBreakOnElasticThings,
    shouldNotBreakOnTheEdgeOfWood,
    shouldLeaveTheBrickBelowWhole,
    shouldBreakFromLowerWhenHitHalfwayBelow,
    shouldNotBreakSoonerWhenHitElsewhere,
    shouldBreakBrickThatFallsTooFar,
    shouldOnlyBreakWhenItLands,
    shouldLeaveLowHeapOfRubbleThatComesToRest,
    shouldCrumbleOnceWhenBrickBreaks,
    shouldNotAddUpFallsWithALandingBetween,
    shouldMakeBrokenBrickWholeAgainAfterRewinding,
    shouldStillMoveTheOtherBrickWhenOneIsBroken,
]
