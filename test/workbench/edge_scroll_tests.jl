using Wonderwerk: scroll_at_edge!, EDGE_WAIT

# Zoomed in on the middle of a wide level, so that it can scroll every way.
function wide_workbench()
    puzzle = Puzzle("T", "G"; world=Point(4000, 2000), fixed=[Floor(6)])
    workbench = Workbench(puzzle)
    resize!(workbench.view, 1280, 720)
    zoom!(workbench, 4, middle_of(board(workbench.view)))
    Wonderwerk.scroll!(workbench.view, Point(1500, 800))
    return workbench
end

# The mouse stays at `at` for `seconds`, or moves on by `step` every frame.
function rest_mouse!(workbench, at, seconds; step=Point(0, 0))
    for _ in 1:round(Int, seconds * 60)
        scroll_at_edge!(workbench, at, 1 / 60)
        at += step
    end
    return workbench.view.corner
end

function shouldScrollTowardsTheEdgeWhereTheMouseRests()
    for (at, way) in ((Point(1270, 360), Point(1, 0)), (Point(4, 360), Point(-1, 0)), (Point(500, 3), Point(0, 1)), (Point(3, 4), Point(-1, 1)))
        #given
        workbench = wide_workbench()
        before = workbench.view.corner
        shown = board(workbench.view)
        at = Point(min(at.x, shown.width - 4), min(at.y, shown.height - 4))

        #when
        after = rest_mouse!(workbench, at, EDGE_WAIT + 1)

        #then
        moved = after - before
        @test sign(moved.x) == way.x
        @test sign(moved.y) == way.y
    end
    return nothing
end

function shouldWaitUntilTheMouseHasRestedAtTheEdge()
    #given
    workbench = wide_workbench()
    before = workbench.view.corner

    #when
    after = rest_mouse!(workbench, Point(4, 360), EDGE_WAIT / 2)

    #then
    @test after == before
    return nothing
end

function shouldNotScrollWhileTheMouseMovesAlongTheEdge()
    #given
    workbench = wide_workbench()
    before = workbench.view.corner

    #when
    after = rest_mouse!(workbench, Point(4, 100), EDGE_WAIT + 1; step=Point(0, 6))

    #then
    @test after == before
    return nothing
end

function shouldNotScrollWithTheMouseAwayFromTheEdge()
    #given
    workbench = wide_workbench()
    before = workbench.view.corner

    #when
    after = rest_mouse!(workbench, Point(300, 300), EDGE_WAIT + 1)

    #then
    @test after == before
    return nothing
end

# Then the view goes along with the ball.
function shouldNotScrollAtTheEdgeWhileTheMachineRuns()
    #given
    workbench = wide_workbench()
    start!(workbench)
    before = workbench.view.corner

    #when
    after = rest_mouse!(workbench, Point(4, 360), EDGE_WAIT + 1)

    #then
    @test after == before
    return nothing
end

edge_scroll_tests = [
    shouldScrollTowardsTheEdgeWhereTheMouseRests,
    shouldWaitUntilTheMouseHasRestedAtTheEdge,
    shouldNotScrollWhileTheMouseMovesAlongTheEdge,
    shouldNotScrollWithTheMouseAwayFromTheEdge,
    shouldNotScrollAtTheEdgeWhileTheMachineRuns,
]
