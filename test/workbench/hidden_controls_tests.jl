# A puzzle names the controls that the player has; without that line there are all of them.
function puzzle_with(line; extra="")
    return read_puzzle("""
        title = "T"
        goal = "G"
        $line
        [[movable]]
        name = "ramp"
        kind = "ramp"
        at = [400, 300]
        length = 200
        [[inventory]]
        name = "spare"
        kind = "ramp"
        length = 200
        $extra
        """)
end

function workbench_with(line)
    workbench = Workbench(puzzle_with(line))
    hover!(workbench, to_screen(workbench.view, Point(400, 300)))
    return workbench
end
spot_actions(workbench) = [spot.action for spot in action_spots(workbench)]

function shouldHaveEveryControlUnlessThePuzzleSaysOtherwise()
    #given
    workbench = workbench_with("")

    #then
    @test spot_actions(workbench) == [TURN_ANTICLOCKWISE, PUT_BACK, TURN_CLOCKWISE]
    @test length(end_handles(workbench)) == 2
    @test length(shown_boxes(workbench)) == 1
    @test !isempty(tooltip(workbench, zoom_spot(workbench, ZOOM_IN)))
    return nothing
end

function shouldStillMoveAndPlayWithoutOtherControls()
    #given
    workbench = workbench_with("controls = []")

    #when
    click!(workbench, to_screen(workbench.view, Point(400, 300)))
    drag!(workbench, Point(500, 350))
    release!(workbench)

    #then
    @test the_ramp(workbench).x == 500

    #when
    click!(workbench, middle_of(PLAY_BUTTON))

    #then
    @test is_running(workbench)
    return nothing
end

function shouldHideTurning()
    #given
    workbench = workbench_with("""controls = ["inventory", "resizing", "zooming"]""")

    #when
    turn!(workbench, Point(400, 300), 1)

    #then
    @test spot_actions(workbench) == [PUT_BACK]
    @test the_ramp(workbench).angle == 0
    return nothing
end

function shouldHideResizing()
    #given
    workbench = workbench_with("""controls = ["turning", "inventory", "zooming"]""")

    #then
    @test isempty(end_handles(workbench))
    return nothing
end

function shouldHideZooming()
    #given
    workbench = workbench_with("""controls = ["turning", "inventory", "resizing"]""")
    size = shown_size(workbench.view)

    #when
    click!(workbench, zoom_spot(workbench, ZOOM_IN))
    zoom!(workbench, 2, Point(400, 300))

    #then
    @test shown_size(workbench.view) == size
    @test tooltip(workbench, zoom_spot(workbench, ZOOM_IN)) == ""
    return nothing
end

# A part must not disappear into an inventory that the player cannot see.
function shouldHideInventoryWithoutLosingParts()
    #given
    workbench = workbench_with("""controls = ["turning", "resizing", "zooming"]""")
    @test isempty(shown_boxes(workbench))
    @test spot_actions(workbench) == [TURN_ANTICLOCKWISE, TURN_CLOCKWISE]

    #when
    put_back!(workbench)

    #then
    @test the_ramp(workbench).x == 400

    #when
    grab!(workbench, Point(400, 300))
    drag!(workbench, Point(1000, 200))
    release!(workbench)

    #then
    @test (the_ramp(workbench).x, the_ramp(workbench).y) == (400, 300)
    return nothing
end

function shouldRejectUnknownControl()
    #when #then
    @test_throws "unknown control" puzzle_with("""controls = ["flying"]""")
    return nothing
end

function shouldRejectSolutionThatNeedsHiddenControl()
    #given
    solution = """
        [[solution]]
        title = "S"
        steps = [{ resize = "ramp", length = 300 }]
        """

    #when
    found = problems(puzzle_with("""controls = ["turning"]"""; extra=solution))

    #then
    @test mentions(found, "cannot be reached")
    return nothing
end

# Such a hint would never go away.
function shouldRejectHintAboutHiddenControl()
    #given
    hint = """
        [[hint]]
        until = "zoomed"
        text = "Zoom in."
        """

    #then
    @test mentions(problems(puzzle_with("""controls = ["turning"]"""; extra=hint)), "hint")
    @test !mentions(problems(puzzle_with("""controls = ["zooming"]"""; extra=hint)), "hint")
    return nothing
end

hidden_controls_tests = [
    shouldHaveEveryControlUnlessThePuzzleSaysOtherwise,
    shouldStillMoveAndPlayWithoutOtherControls,
    shouldHideTurning,
    shouldHideResizing,
    shouldHideZooming,
    shouldHideInventoryWithoutLosingParts,
    shouldRejectUnknownControl,
    shouldRejectSolutionThatNeedsHiddenControl,
    shouldRejectHintAboutHiddenControl,
]
