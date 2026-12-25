using Wonderwerk: ends

# A loose brick stands beside a fixed one, with a plank above and a floor below.
function crowded_board()
    return Workbench([
        Floor(6),
        Basket(700, 12, 130, 70),
        Brick(300, 26, 0),
        Brick(600, 400, 0),
        Ramp(200, 300, 0, 200),
    ])
end

# Drags the brick at (600, 400), and tells where it ends up.
function brick_dropped_at(to; workbench=crowded_board())
    grab!(workbench, Point(600, middle(visible_parts(workbench).bricks[end]).y))
    drag!(workbench, to)
    release!(workbench)
    brick = visible_parts(workbench).bricks[end]
    return Point(brick.x, brick.y)
end

function shouldSlideDroppedPartOutOfAnother()
    for (to, place) in (
        # Beside the other brick, 10 too far to the left.
        (Point(370, 26), Point(380, 26)),
        # On top of it, 10 too low.
        (Point(300, 56), Point(300, 66)),
        # Half in the floor.
        (Point(450, 16), Point(450, 26)),
        # Into a fixed side of the basket, which reaches from 629 to 641.
        (Point(599, 60), Point(589, 60)),
    )
        #when
        found = brick_dropped_at(to)

        #then
        @test distance(found, place) < 1
    end
    return nothing
end

function shouldLeavePartWhereItFits()
    for to in (Point(380, 26), Point(300, 66), Point(200, 326), Point(450, 200))
        @test brick_dropped_at(to) == to
    end
    return nothing
end

function shouldSlideBrickDroppedOntoSpikesOutOfThem()
    #given
    workbench = Workbench([Floor(6), Spikes(600, 300, 200), Brick(600, 450, 0)])

    #when
    found = brick_dropped_at(Point(600, 300); workbench)

    #then
    @test distance(found, Point(600, 321)) < 1
    return nothing
end

function shouldGoBackWhenThereIsNoRoomNearby()
    @test brick_dropped_at(Point(300, 26)) == Point(600, 400)
    return nothing
end

function shouldGoBackToTheInventoryWhenThereIsNoRoomNearby()
    #given
    workbench = Workbench(brick_puzzle())

    #when
    take!(workbench, 1, Point(300, 400))
    release!(workbench)

    #then
    @test length(visible_parts(workbench).bricks) == 1
    @test length(inventory(workbench)) == 1
    return nothing
end

# The brick lies on the right half of the plank, which can only go down.
function shouldMovePlankAsideWhenTurnedIntoAnother()
    #given
    workbench = Workbench([Ramp(300, 300, 0, 200), Brick(370, 326, 0)])
    plank = only(named for named in workbench.placed if named.part isa Ramp)
    @assert Wonderwerk.is_turn_blocked(workbench, plank, -1)

    #when
    turned = turn!(workbench, plank, -1)

    #then
    @test turned
    @test plank.part.angle != 0
    @test Wonderwerk.fits(workbench, plank)
    @test distance(middle(plank.part), Point(300, 300)) <= Wonderwerk.LONGEST_SLIDE
    return nothing
end

# The plank would swing far into the bricks above and below it, with no room nearby.
function shouldNotTurnPartIntoAnother()
    #given
    workbench = Workbench([Ramp(300, 300, 0, 200), Brick(300, 340, 0), Brick(300, 260, 0)])

    #when
    turn!(workbench, Point(230, 300), 6)

    #then
    @test only(visible_parts(workbench).ramps).angle == 0
    return nothing
end

function shouldNotStretchPlankIntoAnother()
    #given
    workbench = Workbench([Ramp(300, 300, 0, 200), Brick(500, 300, 0)])
    hover!(workbench, to_screen(workbench.view, Point(300, 300)))
    handle = end_handles(workbench)[2]

    #when
    click!(workbench, handle)
    drag!(workbench, to_world(workbench.view, handle) + Point(150, 0))
    release!(workbench)

    #then
    ramp = only(visible_parts(workbench).ramps)
    @test 200 <= ramp.length
    @test last(ends(ramp)).x + THICKNESS / 2 <= 460
    return nothing
end

# Its corner would dip into the floor, so it rises a little.
function shouldLiftBrickThatIsTurnedOnTheFloor()
    #given
    workbench = Workbench([Floor(6), Brick(300, 26, 0)])

    #when
    turn!(workbench, Point(300, 26), 2)

    #then
    brick = only(visible_parts(workbench).bricks)
    @test abs(brick.angle) ≈ pi / 2
    @test brick.x ≈ 300 atol = 1
    @test 46 - 1 <= brick.y < 60
    return nothing
end

function shouldTellWhileHeldPartOverlapsAnother()
    #given
    workbench = crowded_board()
    tells() = Wonderwerk.overlaps(workbench)
    before = tells()
    grab!(workbench, Point(600, middle(visible_parts(workbench).bricks[end]).y))

    for (to, expected) in (
        (Point(450, 200), false),
        # Into the other brick, the floor, the plank and a side of the basket.
        (Point(370, 26), true),
        (Point(450, 16), true),
        (Point(200, 310), true),
        (Point(599, 60), true),
        # Just beside the other brick.
        (Point(380, 26), false),
    )
        #when
        drag!(workbench, to)

        #then
        @test tells() == expected
    end

    #when
    release!(workbench)

    #then
    @test !before
    @test !tells()
    return nothing
end

# The brick lies on the right half of the plank, which can only go down.
function shouldTellWhichWayAPartCannotTurn()
    #given
    workbench = Workbench([Ramp(300, 300, 0, 200), Brick(370, 326, 0)])
    plank = only(named for named in workbench.placed if named.part isa Ramp)
    before = plank.part.angle

    #when
    blocked(turns) = Wonderwerk.is_turn_blocked(workbench, plank, turns)

    #then
    @test blocked(-1)
    @test !blocked(1)
    @test plank.part.angle == before
    @test !Wonderwerk.is_running(workbench)
    return nothing
end

# How far a part reaches to the right, past its middle.
right_end(part) = maximum(o -> maximum(c -> c.x, o.corners) + o.radius, Wonderwerk.outlines(part))

function shouldTellWhileHeldPartHangsOverTheEdge()
    #given
    workbench = crowded_board()
    edge = workbench.puzzle.world.x
    grab!(workbench, Point(600, middle(visible_parts(workbench).bricks[end]).y))

    #when
    drag!(workbench, Point(edge - 10, 300))

    #then
    @test Wonderwerk.overlaps(workbench)
    return nothing
end

function shouldMovePartThatHangsOverTheEdgeInside()
    #given
    workbench = crowded_board()
    edge = workbench.puzzle.world.x

    #when
    found = brick_dropped_at(Point(edge - 10, 300); workbench)
    brick = visible_parts(workbench).bricks[end]

    #then
    @test right_end(brick) <= edge + 0.5
    @test right_end(brick) > edge - 2
    @test found.y ≈ 300
    return nothing
end

function shouldMoveLongPlankThatHangsFarOverTheEdgeInside()
    #given
    workbench = crowded_board()
    edge = workbench.puzzle.world.x
    plank = only(named for named in workbench.placed if named.part isa Ramp)
    grab!(workbench, middle(plank.part))

    #when
    drag!(workbench, Point(edge - 30, 450))
    release!(workbench)

    #then
    @test right_end(plank.part) <= edge + 0.5
    @test middle(plank.part).y ≈ 450
    return nothing
end

# A plank whose end lies at `joint`, going down to the right at `degrees`.
plank_from(joint, degrees; length=200) = Ramp(joint.x + length / 2 * cosd(degrees), joint.y + length / 2 * sind(degrees), deg2rad(degrees), length)

function shouldLetPlanksMeetEndToEndSoThatTheSlopeIsSmooth()
    for degrees in (-30, -45, -10)
        #given
        joint = Point(300, 300)
        workbench = Workbench([Floor(6), Ramp(joint.x - 100cosd(45), joint.y + 100sind(45), -pi / 4, 200), Ramp(600, 500, deg2rad(degrees), 200)])
        lower = plank_from(joint, degrees)

        #when
        grab!(workbench, Point(600, 500))
        drag!(workbench, middle(lower))
        release!(workbench)

        #then
        @test distance(middle(visible_parts(workbench).ramps[end]), middle(lower)) < 1
    end
    return nothing
end

function shouldNotLetAPlankEndPokeThroughAnother()
    #given
    workbench = Workbench([Floor(6), Ramp(300, 300, 0, 200), Ramp(600, 500, pi / 2, 100)])

    #when
    grab!(workbench, Point(600, 500))
    drag!(workbench, Point(300, 320))
    release!(workbench)

    #then
    @test middle(visible_parts(workbench).ramps[end]).y >= 300 + 50 + Wonderwerk.THICKNESS / 2
    return nothing
end

overlap_tests = [
    shouldLetPlanksMeetEndToEndSoThatTheSlopeIsSmooth,
    shouldNotLetAPlankEndPokeThroughAnother,
    shouldMovePlankAsideWhenTurnedIntoAnother,
    shouldTellWhichWayAPartCannotTurn,
    shouldTellWhileHeldPartOverlapsAnother,
    shouldLiftBrickThatIsTurnedOnTheFloor,
    shouldSlideDroppedPartOutOfAnother,
    shouldLeavePartWhereItFits,
    shouldSlideBrickDroppedOntoSpikesOutOfThem,
    shouldGoBackWhenThereIsNoRoomNearby,
    shouldGoBackToTheInventoryWhenThereIsNoRoomNearby,
    shouldNotTurnPartIntoAnother,
    shouldNotStretchPlankIntoAnother,
    shouldTellWhileHeldPartHangsOverTheEdge,
    shouldMovePartThatHangsOverTheEdgeInside,
    shouldMoveLongPlankThatHangsFarOverTheEdgeInside,
]
