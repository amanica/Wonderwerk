brick_puzzle() = read_puzzle("""
    title = "T"
    goal = "G"
    [[fixed]]
    kind = "floor"
    height = 6
    [[movable]]
    name = "loose"
    kind = "brick"
    at = [300, 400]
    angle = 90
    [[inventory]]
    name = "spare"
    kind = "brick"
    """)

loose_brick(workbench) = first(visible_parts(workbench).bricks)

function shouldReadBrickWithItsAngle()
    #given
    brick = loose_brick(Workbench(brick_puzzle()))

    #then
    @test (brick.x, brick.y) == (300, 400)
    @test brick.angle ≈ pi / 2
    return nothing
end

function shouldTakeBrickFromTheInventory()
    #given
    workbench = Workbench(brick_puzzle())
    boxes = shown_boxes(workbench)
    @test length(boxes) == 1

    #when
    isempty(boxes) || click!(workbench, middle_of(first(boxes).area))
    drag!(workbench, Point(600, 200))
    release!(workbench)

    #then
    @test [(brick.x, brick.y) for brick in visible_parts(workbench).bricks[2:end]] == [(600, 200)]
    return nothing
end

# The brick stands upright: 40 wide and 80 high.
function shouldOnlyGrabBrickWhereItIs()
    for (off, moves) in ((Point(15, 35), true), (Point(-15, -35), true), (Point(35, 0), false))
        #given
        workbench = Workbench([Brick(300, 400, pi / 2)])
        at = Point(300, 400) + off

        #when
        grab!(workbench, at)
        drag!(workbench, at + Point(100, 0))
        release!(workbench)

        #then
        @test loose_brick(workbench).x == (moves ? 400 : 300)
    end
    return nothing
end

# Two clicks make a brick that lies flat stand upright.
function shouldTurnBrickAnEighthWithEveryClick()
    #given
    workbench = Workbench([Brick(300, 400, 0)])

    #when
    turn!(workbench, Point(300, 400), 1)

    #then
    @test loose_brick(workbench).angle ≈ -pi / 4

    #when
    turn!(workbench, Point(300, 400), -3)

    #then
    @test loose_brick(workbench).angle ≈ pi / 2
    return nothing
end

function shouldOfferToTurnBrick()
    #given
    workbench = Workbench(brick_puzzle())

    #when
    hover!(workbench, to_screen(workbench.view, Point(300, 400)))

    #then
    @test spot_actions(workbench) == [TURN_ANTICLOCKWISE, PUT_BACK, TURN_CLOCKWISE]
    return nothing
end

function shouldNotBeFinishedWhileBrickStillFalls()
    #given
    workbench = Workbench([Floor(6), Brick(300, 1500, 0)])

    #when
    start!(workbench)
    advance!(workbench, 1.0)

    #then
    @test !is_finished(workbench)

    #when
    advance!(workbench, 5.0)

    #then
    @test is_finished(workbench)
    return nothing
end

function shouldChangeHashWhenBrickChanges()
    #given
    with_bricks(fixed, movable) = Puzzle("T", "G"; fixed, movable=["brick" => movable])
    puzzles = [
        with_bricks([Floor(6)], Brick(100, 100, 0)),
        with_bricks([Floor(6)], Brick(101, 100, 0)),
        with_bricks([Floor(6)], Brick(100, 100, 1)),
        with_bricks([Floor(6), Brick(400, 100, 0)], Brick(100, 100, 0)),
    ]

    #then
    @test allunique(puzzle_hash.(puzzles))
    return nothing
end

# Drags the right end of a brick that lies flat by `by`.
function brick_after_dragging_its_end(by)
    workbench = Workbench([Brick(300, 400, 0)])
    hover!(workbench, to_screen(workbench.view, Point(300, 400)))
    handles = end_handles(workbench)
    @test length(handles) == 2
    if length(handles) == 2
        click!(workbench, handles[2])
        drag!(workbench, to_world(workbench.view, handles[2]) + by)
        release!(workbench)
    end
    return loose_brick(workbench)
end

function shouldMakeBrickShorterButNeverLongerThanNormal()
    for (by, left) in ((-20, 60), (-40, 40), (-70, 40), (50, 80))
        #when
        brick = brick_after_dragging_its_end(Point(by, 0))

        #then
        @test (by => brick.length) == (by => left)
        # The other end stays in place.
        @test brick.x - brick.length / 2 ≈ 260
    end
    return nothing
end

function shouldReadBrickThatIsShorter()
    #given
    puzzle = read_puzzle("""
        title = "T"
        goal = "G"
        [[movable]]
        name = "half"
        kind = "brick"
        at = [300, 400]
        length = 40
        """)

    #then
    @test loose_brick(Workbench(puzzle)).length == 40
    return nothing
end

function shouldNotGrabShortBrickPastItsEnd()
    #given
    workbench = Workbench([Brick(300, 400, 0, 40)])

    #when
    grab!(workbench, Point(332, 400))
    drag!(workbench, Point(432, 400))
    release!(workbench)

    #then
    @test loose_brick(workbench).x == 300
    return nothing
end

function shouldChangeHashWhenBrickIsShorter()
    #given
    with(brick) = Puzzle("T", "G"; movable=["brick" => brick])

    #then
    @test puzzle_hash(with(Brick(300, 400, 0, 40))) != puzzle_hash(with(Brick(300, 400, 0)))
    return nothing
end

brick_handling_tests = [
    shouldMakeBrickShorterButNeverLongerThanNormal,
    shouldReadBrickThatIsShorter,
    shouldNotGrabShortBrickPastItsEnd,
    shouldChangeHashWhenBrickIsShorter,
    shouldReadBrickWithItsAngle,
    shouldTakeBrickFromTheInventory,
    shouldOnlyGrabBrickWhereItIs,
    shouldTurnBrickAnEighthWithEveryClick,
    shouldOfferToTurnBrick,
    shouldNotBeFinishedWhileBrickStillFalls,
    shouldChangeHashWhenBrickChanges,
]
