# A level ramp from x = 300 to x = 500, with handles just past both ends.
resizable_workbench() = Workbench(
    Puzzle(
        "T",
        "G";
        fixed=[Floor(6), Ball(700, 300, 18)],
        movable=["ramp" => Ramp(400, 300, 0, 200), "ball" => Ball(100, 300, 18)],
    ),
)
the_ramp(workbench) = only(visible_parts(workbench).ramps)

function point_at_ramp!(workbench)
    hover!(workbench, to_screen(workbench.view, Point(400, 300)))
    return end_handles(workbench)
end

# Drags the right end; `by` is in the world.
function drag_right_end!(workbench, by)
    handle = last(point_at_ramp!(workbench))
    click!(workbench, handle)
    drag!(workbench, to_world(workbench.view, handle) + by)
    release!(workbench)
    return nothing
end

function shouldShowHandlesAtBothEndsOfPlank()
    #given
    workbench = resizable_workbench()

    #when
    handles = point_at_ramp!(workbench)

    #then
    @test length(handles) == 2
    @test distance(first(handles), to_screen(workbench.view, Point(300, 300))) < 40
    @test distance(last(handles), to_screen(workbench.view, Point(500, 300))) < 40
    @test tooltip(workbench, last(handles)) == "Drag to make longer or shorter"

    #when
    hover!(workbench, to_screen(workbench.view, Point(100, 300)))

    #then
    @test isempty(end_handles(workbench))
    return nothing
end

function shouldStretchPlankAndKeepItsOtherEnd()
    #given
    workbench = resizable_workbench()

    #when
    drag_right_end!(workbench, Point(100, 0))

    #then
    ramp = the_ramp(workbench)
    @test ramp.length ≈ 300
    @test ramp.x - ramp.length / 2 ≈ 300
    @test (ramp.y, ramp.angle) == (300, 0)
    return nothing
end

function shouldShortenPlank()
    #given
    workbench = resizable_workbench()

    #when
    drag_right_end!(workbench, Point(-60, 0))

    #then
    @test the_ramp(workbench).length ≈ 140
    return nothing
end

# Steps make it easy to get the same length twice.
function shouldResizeInStepsAndWithinLimits()
    #given
    workbench = Workbench([Ramp(400, 300, 0, 200)])

    #when
    drag_right_end!(workbench, Point(33, 0))

    #then
    @test the_ramp(workbench).length ≈ 240

    #when
    drag_right_end!(workbench, Point(-900, 0))

    #then
    @test the_ramp(workbench).length ≈ 40

    #when
    drag_right_end!(workbench, Point(5000, 0))

    #then
    @test the_ramp(workbench).length ≈ 600
    return nothing
end

function shouldRewindWhenPlankIsResizedWhileRunning()
    #given
    workbench = resizable_workbench()
    start!(workbench)
    advance!(workbench, 0.5)

    #when
    drag_right_end!(workbench, Point(100, 0))

    #then
    @test !is_running(workbench)
    @test the_ramp(workbench).length ≈ 300
    return nothing
end

function shouldReadSolutionThatResizes()
    #given
    text = """
        title = "T"
        goal = "G"
        [[solution]]
        title = "S"
        steps = [{ resize = "plank", length = 300 }]
        """

    #when
    step = only(only(read_puzzle(text).solutions).steps)

    #then
    @test step.kind == RESIZE
    @test step.part == "plank"
    @test step.length == 300
    return nothing
end

function shouldRejectSolutionWithImpossibleLength()
    #given
    solutions = [Solution("S", [Step(RESIZE, "ramp"; length=5000)])]
    puzzle = Puzzle(
        "T", "G"; fixed=[Floor(6)], movable=["ramp" => Ramp(400, 300, 0, 200)], solutions
    )

    #when
    found = problems(puzzle)

    #then
    @test mentions(found, "cannot be reached")
    return nothing
end

function shouldHavePuzzleThatNeedsResizing()
    #given
    puzzles = first(adventures()).puzzles
    resizes(solution) = any(step -> step.kind == RESIZE, solution.steps)

    #then
    @test any(puzzle -> all(resizes, puzzle.solutions), puzzles)
    return nothing
end

resizing_tests = [
    shouldShowHandlesAtBothEndsOfPlank,
    shouldStretchPlankAndKeepItsOtherEnd,
    shouldShortenPlank,
    shouldResizeInStepsAndWithinLimits,
    shouldRewindWhenPlankIsResizedWhileRunning,
    shouldReadSolutionThatResizes,
    shouldRejectSolutionWithImpossibleLength,
    shouldHavePuzzleThatNeedsResizing,
]
