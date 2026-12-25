# Has every control and both kinds of planks, whatever the tutorial looks like.
practice_puzzle() = read_puzzle(read(joinpath(@__DIR__, "..", "puzzles", "practice.toml"), String))

bridge_puzzle() = only(q for q in first(adventures()).puzzles if q.title == "Mind the gap")

function shouldHoldStillWhilePaused()
    #given
    workbench = Workbench(practice_puzzle())
    start!(workbench)
    advance!(workbench, 1.0)
    before = first(visible_parts(workbench).balls).x

    #when
    pause!(workbench)
    advance!(workbench, 1.0)

    #then
    @test first(visible_parts(workbench).balls).x == before

    #when
    start!(workbench)
    advance!(workbench, 1.0)

    #then
    @test first(visible_parts(workbench).balls).x > before
    return nothing
end

function shouldShowShortcutWhenMouseIsOverPlayButton()
    #given
    workbench = Workbench(practice_puzzle())

    #then
    @test tooltip(workbench, middle_of(PLAY_BUTTON)) == "Play (SPACE, or double-click the background)"

    #when
    start!(workbench)

    #then
    @test tooltip(workbench, middle_of(PLAY_BUTTON)) == "Pause (SPACE)"
    @test tooltip(workbench, middle_of(RESET_BUTTON)) == "Rewind, keep my changes (R, or click the background)"
    @test tooltip(workbench, Point(450, 300)) == ""
    return nothing
end

function shouldPlayAndPauseByClickingTheButton()
    #given
    workbench = Workbench(practice_puzzle())

    #when
    click!(workbench, middle_of(PLAY_BUTTON))

    #then
    @test is_running(workbench)

    #when
    click!(workbench, middle_of(PLAY_BUTTON))

    #then
    @test is_paused(workbench)

    #when
    click!(workbench, middle_of(RESET_BUTTON))

    #then
    @test !is_running(workbench)
    return nothing
end

function shouldExplainTheControlsOneStepAtATime()
    #given
    workbench = Workbench(practice_puzzle())

    #then
    @test occursin("Drag", hint(workbench))

    #when
    grab!(workbench, Point(230, 380))
    drag!(workbench, Point(200, 410))
    release!(workbench)

    #then
    @test occursin("round arrow", hint(workbench))

    #when
    turn!(workbench, Point(200, 410), 1)

    #then
    @test occursin("SPACE", hint(workbench))

    #when
    start!(workbench)

    #then
    @test occursin("R ", hint(workbench))
    return nothing
end

function shouldStopGivingAdviceOnceSolved()
    #given
    workbench = Workbench(bridge_puzzle())
    take!(workbench, 1, Point(320, 380))
    start!(workbench)
    @test !isempty(hint(workbench))

    #when
    advance!(workbench, 12.0)

    #then
    @test is_solved(workbench)
    @test isempty(hint(workbench))
    return nothing
end

spot_of(workbench, action) =
    only(spot.at for spot in action_spots(workbench) if spot.action == action)

function shouldOfferActionsWhenMouseIsOverMovablePart()
    #given
    workbench = Workbench(practice_puzzle())

    #when
    hover!(workbench, Point(230, 220))

    #then
    @test [spot.action for spot in action_spots(workbench)] ==
        [TURN_ANTICLOCKWISE, PUT_BACK, TURN_CLOCKWISE]

    #when
    hover!(workbench, Point(110, 100))

    #then
    @test isempty(action_spots(workbench))
    return nothing
end

function shouldKeepActionsWhileMouseMovesToThem()
    #given
    workbench = Workbench(practice_puzzle())
    hover!(workbench, Point(230, 220))
    target = spot_of(workbench, TURN_CLOCKWISE)

    #when
    for k in 0:10
        hover!(workbench, Point(230, 220) + k / 10 * (target - Point(230, 220)))
    end

    #then
    @test length(action_spots(workbench)) == 3
    return nothing
end

function shouldDoTheActionThatIsClicked()
    #given
    workbench = Workbench(practice_puzzle())
    hover!(workbench, Point(230, 220))

    #when
    click!(workbench, spot_of(workbench, TURN_CLOCKWISE))

    #then
    @test first(visible_parts(workbench).ramps).angle ≈ deg2rad(-22.5)

    #when
    click!(workbench, spot_of(workbench, PUT_BACK))

    #then
    @test isempty(visible_parts(workbench).ramps)
    @test length(inventory(workbench)) == 1
    return nothing
end

function shouldSayWhichPartsAreFixed()
    #given
    workbench = Workbench(practice_puzzle())

    #then
    @test tooltip(workbench, Point(110, 100)) == "Fixed in place"
    @test tooltip(workbench, Point(230, 220)) == ""
    return nothing
end

function first_seesaw_and_its_middle(workbench)
    seesaw = first(visible_parts(workbench).seesaws)
    return seesaw, Point(seesaw.x, seesaw.y)
end

function shouldOfferTurningForSeesaw()
    #given
    workbench = Workbench(practice_puzzle())
    _, at = first_seesaw_and_its_middle(workbench)

    #when
    hover!(workbench, to_screen(workbench.view, at))

    #then
    @test [spot.action for spot in action_spots(workbench)] ==
        [TURN_ANTICLOCKWISE, PUT_BACK, TURN_CLOCKWISE]
    return nothing
end

function shouldTurnFurtherByDraggingATurnButton()
    #given
    workbench = Workbench(practice_puzzle())
    hover!(workbench, Point(230, 220))
    part = workbench.pointed.part
    clockwise, anticlockwise = Wonderwerk.turned(part, 1), Wonderwerk.turned(part, -2)
    at = spot_of(workbench, Wonderwerk.TURN_ANTICLOCKWISE)

    #when
    click!(workbench, at)
    drag!(workbench, Wonderwerk.to_world(workbench.view, at + Point(0, -32)))
    up = part.angle
    drag!(workbench, Wonderwerk.to_world(workbench.view, at + Point(40, 16)))
    Wonderwerk.drop!(workbench, at)

    #then
    @test up ≈ clockwise
    @test part.angle ≈ anticlockwise atol = 1e-9
    return nothing
end

function shouldTurnSeesawBothWays()
    #given
    workbench = Workbench(practice_puzzle())
    seesaw, at = first_seesaw_and_its_middle(workbench)

    #when
    turn!(workbench, at, 2)

    #then
    @test abs(seesaw.angle) ≈ deg2rad(15)

    #when
    turn!(workbench, at, -2)

    #then
    @test seesaw.angle ≈ 0 atol = 1e-9
    return nothing
end

# The engine would push a seesaw back that starts past its limit.
function shouldNotTurnSeesawFurtherThanItCanTip()
    #given
    workbench = Workbench([Seesaw(480, 300, 0, 240)])
    seesaw, at = first_seesaw_and_its_middle(workbench)

    #when
    foreach(_ -> turn!(workbench, at, 1), 1:10)

    #then
    @test abs(seesaw.angle) ≈ deg2rad(22.5)
    return nothing
end

function shouldStartLevelOverWithEverythingWhereItBegan()
    #given
    puzzle = bridge_puzzle()
    workbench = Workbench(puzzle)
    take!(workbench, 1, Point(320, 380))
    release!(workbench)
    start!(workbench)

    #when
    click!(workbench, middle_of(START_OVER_BUTTON))

    #then
    @test !is_running(workbench)
    @test length(inventory(workbench)) == length(puzzle.inventory)
    @test length(visible_parts(workbench).ramps) == length(puzzle.fixed.ramps)
    return nothing
end

# Start over sits right beside rewind, so a slip of the mouse can be undone.
function shouldUndoStartOverWithRewindRightAfterIt()
    #given
    puzzle = bridge_puzzle()
    workbench = Workbench(puzzle)
    take!(workbench, 1, Point(320, 380))
    release!(workbench)
    built = length(workbench.placed)
    start!(workbench)
    click!(workbench, middle_of(START_OVER_BUTTON))

    #when
    click!(workbench, middle_of(RESET_BUTTON))

    #then
    @test length(workbench.placed) == built
    @test length(inventory(workbench)) == length(puzzle.inventory) - 1
    @test !is_running(workbench)
    return nothing
end

function shouldNotUndoStartOverOnceSomethingChanged()
    #given
    puzzle = bridge_puzzle()
    workbench = Workbench(puzzle)
    take!(workbench, 1, Point(320, 380))
    release!(workbench)
    click!(workbench, middle_of(START_OVER_BUTTON))
    start!(workbench)

    #when
    click!(workbench, middle_of(RESET_BUTTON))

    #then
    @test length(inventory(workbench)) == length(puzzle.inventory)
    return nothing
end

function shouldExplainTheDifferenceBetweenRewindAndStartOver()
    #given
    workbench = Workbench(practice_puzzle())

    #when
    rewind = tooltip(workbench, middle_of(RESET_BUTTON))
    start_over = tooltip(workbench, middle_of(START_OVER_BUTTON))

    #then
    @test rewind == "Rewind, keep my changes (R, or click the background)"
    @test start_over == "Start level over (BACKSPACE)"
    return nothing
end

function shouldKeepActionButtonsReachableWhenZoomedIn()
    #given
    workbench = Workbench(practice_puzzle())
    ramp = first(visible_parts(workbench).ramps)
    at = to_screen(workbench.view, Point(ramp.x, ramp.y))
    zoom!(workbench.view, 2, at)

    #when
    hover!(workbench, at)
    before = ramp.angle
    click!(workbench, spot_of(workbench, TURN_CLOCKWISE))

    #then
    @test distance(spot_of(workbench, PUT_BACK), at) < 70
    @test ramp.angle ≈ before - deg2rad(7.5)
    return nothing
end

function shouldMoveOnFromZoomHintOnceZoomedIn()
    #given
    puzzle = read_puzzle("""
        title = "T"
        goal = "G"
        world = [2000, 1200]
        [[hint]]
        until = "zoomed"
        text = "Zoom in"
        """)
    workbench = Workbench(puzzle)

    #when
    zoom!(workbench, 0.9, Point(300, 200))

    #then
    @test hint(workbench) == "Zoom in"

    #when
    zoom!(workbench, 1.5, Point(300, 200))

    #then
    @test hint(workbench) == ""
    return nothing
end

falling_ball_puzzle() = Puzzle("T", "G"; fixed=[Floor(6), Ball(300, 400, 18)])

function shouldOfferToPlayAgainOnceEverythingHasStopped()
    #given
    workbench = Workbench(falling_ball_puzzle())
    start!(workbench)

    #when
    advance!(workbench, 6.0)

    #then
    @test is_finished(workbench)
    @test tooltip(workbench, middle_of(PLAY_BUTTON)) == "Play again (SPACE, or double-click the background)"
    return nothing
end

function shouldPlayFromTheBeginningOnceEverythingHasStopped()
    #given
    workbench = Workbench(falling_ball_puzzle())
    start!(workbench)
    advance!(workbench, 6.0)

    #when
    click!(workbench, middle_of(PLAY_BUTTON))

    #then
    @test is_running(workbench)
    @test !is_paused(workbench)
    @test first(visible_parts(workbench).balls).y == 400
    return nothing
end

# The player does not have to wait for a ball that is out of sight.
function shouldFinishWhenBallRollsOutOfTheWorld()
    #given
    puzzle = Puzzle("T", "G"; fixed=[Floor(6), Ball(700, 300, 18), Ramp(750, 200, -0.3, 200)])
    workbench = Workbench(puzzle)
    start!(workbench)

    #when
    advance!(workbench, 8.0)

    #then
    @test first(visible_parts(workbench).balls).x > puzzle.world.x
    @test is_finished(workbench)
    return nothing
end

# The ball stops after about six seconds, but leaves the seesaw swinging.
function shouldNotWaitLongForAnEmptySeesaw()
    #given
    workbench = Workbench(practice_puzzle())
    start!(workbench)

    #when
    advance!(workbench, 12.0)

    #then
    @test is_finished(workbench)
    return nothing
end

function stopped_workbench(puzzle)
    workbench = Workbench(puzzle)
    start!(workbench)
    advance!(workbench, 15.0)
    @test is_finished(workbench)
    return workbench
end

function shouldRewindWhenPartIsDraggedAfterEverythingHasStopped()
    #given
    workbench = stopped_workbench(practice_puzzle())

    #when
    click!(workbench, to_screen(workbench.view, Point(230, 380)))
    drag!(workbench, Point(250, 400))

    #then
    @test !is_running(workbench)
    @test first(visible_parts(workbench).ramps).x ≈ 250
    @test first(visible_parts(workbench).balls).x == 110
    return nothing
end

function shouldRewindWhenPartIsTakenAfterEverythingHasStopped()
    #given
    workbench = stopped_workbench(bridge_puzzle())

    #when
    click!(workbench, middle_of(Wonderwerk.inventory_slot(1)))

    #then
    @test !is_running(workbench)
    @test isempty(inventory(workbench))
    return nothing
end

function shouldRewindWhenPartIsTurnedAfterEverythingHasStopped()
    #given
    workbench = stopped_workbench(practice_puzzle())

    #when
    hover!(workbench, to_screen(workbench.view, Point(230, 380)))

    #then
    @test length(action_spots(workbench)) == 3
    @test is_running(workbench)

    #when
    isempty(action_spots(workbench)) || click!(workbench, spot_of(workbench, TURN_CLOCKWISE))

    #then
    @test !is_running(workbench)
    @test first(visible_parts(workbench).ramps).angle ≈ deg2rad(-22.5)
    return nothing
end

function shouldGrabSeesawWhereItCameToRest()
    #given
    puzzle = Puzzle(
        "T", "G"; fixed=[Floor(6), Ball(380, 400, 18)], movable=["s" => Seesaw(300, 300, 0, 240)]
    )
    workbench = stopped_workbench(puzzle)
    seesaw = first(visible_parts(workbench).seesaws)
    @test abs(seesaw.angle) > 0.2
    seen = Point(300, 300) + 110 * Point(cos(seesaw.angle), sin(seesaw.angle))

    #when
    click!(workbench, to_screen(workbench.view, seen))
    drag!(workbench, seen + Point(50, 0))

    #then
    @test !is_running(workbench)
    @test first(visible_parts(workbench).seesaws).x ≈ 350
    return nothing
end

function shouldNotRewindWhenClickingBesideTheParts()
    #given
    workbench = stopped_workbench(practice_puzzle())

    #when
    click!(workbench, to_screen(workbench.view, Point(800, 500)))

    #then
    @test is_running(workbench)
    return nothing
end

other_buttons() =
    [
        RESET_BUTTON,
        CLOSE_BUTTON,
        SPEED_SLIDER,
        START_OVER_BUTTON,
        NEXT_BUTTON,
        Wonderwerk.inventory_slot(1),
    ]

function shouldMakePlayButtonTheBiggest()
    #given
    size(button) = button.width * button.height

    #when
    biggest_other = maximum(size, other_buttons())

    #then
    @test size(PLAY_BUTTON) > biggest_other
    return nothing
end

function shouldNotLetButtonsOverlap()
    #given
    buttons = [PLAY_BUTTON; other_buttons()]
    overlap(a, b) =
        a.x < b.x + b.width && b.x < a.x + a.width && a.y < b.y + b.height && b.y < a.y + a.height

    #when
    overlapping = [(a, b) for a in buttons for b in buttons if a != b && overlap(a, b)]

    #then
    @test isempty(overlapping)
    return nothing
end

zoom_actions() = (ZOOM_OUT, SHOW_ALL, ZOOM_IN)
zoom_spot(workbench, action) = middle_of(zoom_button(workbench.view, action))

function tower_workbench()
    puzzle = Puzzle("T", "G"; world=Point(1800, 6100), fixed=[Floor(6), Ball(900, 6000, 18)])
    workbench = Workbench(puzzle)
    fit!(workbench.view)
    return workbench
end

# The width on the screen of 100 pixels in the world.
shown_size(view) = to_screen(view, Point(100, 0)).x - to_screen(view, Point(0, 0)).x

function shouldKeepZoomButtonsOnTheBoardJustBelowTheMinimap()
    #given
    workbench = tower_workbench()

    for (width, height) in ((1020, 560), (1890, 1052))
        #when
        resize!(workbench.view, width, height)
        zoom!(workbench, 4, middle_of(board(workbench.view)))
        buttons = [zoom_button(workbench.view, action) for action in zoom_actions()]
        map = minimap_area(workbench.view)

        #then
        @test all(b -> is_inside(b, board(workbench.view)), buttons)
        @test all(b -> 0 < b.y - bottom_of(map) < 20, buttons)
        @test all(b -> is_inside(b, map_panel(workbench.view)), buttons)
        @test buttons[1].x < buttons[2].x < buttons[3].x
    end
    return nothing
end

function shouldMoveZoomButtonsWithTheMinimap()
    #given
    workbench = tower_workbench()
    zoom!(workbench, 4, middle_of(board(workbench.view)))
    before = zoom_button(workbench.view, SHOW_ALL)

    #when
    workbench.view.map_corner = Point(100, 200)

    #then
    after = zoom_button(workbench.view, SHOW_ALL)
    map = minimap_area(workbench.view)
    @test after != before
    @test 0 < after.y - bottom_of(map) < 20
    return nothing
end

function shouldKeepZoomButtonsInTheTopRightOfTheBoardWithoutMinimap()
    #given
    workbench = tower_workbench()

    #when
    buttons = [zoom_button(workbench.view, action) for action in zoom_actions()]

    #then
    shown = board(workbench.view)
    @test minimap_area(workbench.view) === nothing
    @test all(b -> is_inside(b, shown), buttons)
    @test all(b -> b.y - shown.y < 40, buttons)
    @test shown.width - (last(buttons).x + last(buttons).width) < 40
    return nothing
end

function shouldZoomAroundTheMiddleWithTheButtons()
    #given
    workbench = tower_workbench()
    center = middle_of(board(workbench.view))
    place, size = to_world(workbench.view, center), shown_size(workbench.view)

    #when
    click!(workbench, zoom_spot(workbench, ZOOM_IN))

    #then
    @test shown_size(workbench.view) ≈ wheel_zoom(Point(0, 1)) * size
    @test distance(to_world(workbench.view, center), place) < 1e-6

    #when
    click!(workbench, zoom_spot(workbench, ZOOM_OUT))

    #then
    @test shown_size(workbench.view) ≈ size
    return nothing
end

function shouldGoOnZoomingWhileAZoomButtonIsDraggedUpOrRight()
    #given
    workbench = tower_workbench()
    zoom!(workbench, 4, middle_of(board(workbench.view)))
    spot = zoom_spot(workbench, ZOOM_IN)
    click!(workbench, spot)
    size = shown_size(workbench.view)

    #when
    Wonderwerk.explore!(workbench, spot + Point(0, -64))

    #then
    @test shown_size(workbench.view) > 1.5 * size

    #when
    Wonderwerk.explore!(workbench, spot + Point(-64, 0))

    #then
    @test shown_size(workbench.view) ≈ size / wheel_zoom(Point(0, 4)) rtol = 1e-6
    Wonderwerk.drop!(workbench, spot)
    @test workbench.tool == Wonderwerk.NO_TOOL
    return nothing
end

function shouldZoomOutWhenTheMinusButtonIsDraggedDown()
    #given
    workbench = tower_workbench()
    zoom!(workbench, 8, middle_of(board(workbench.view)))
    spot = zoom_spot(workbench, ZOOM_OUT)
    click!(workbench, spot)
    size = shown_size(workbench.view)

    #when
    Wonderwerk.explore!(workbench, spot + Point(0, 32))

    #then
    @test shown_size(workbench.view) < size
    return nothing
end

function shouldShowTheWholeLevelWithTheButton()
    #given
    workbench = tower_workbench()
    size = shown_size(workbench.view)
    zoom!(workbench, 5, Point(300, 100))

    #when
    click!(workbench, zoom_spot(workbench, SHOW_ALL))

    #then
    @test shown_size(workbench.view) ≈ size
    return nothing
end

function shouldExplainTheZoomButtons()
    #given
    workbench = tower_workbench()

    #then
    @test [tooltip(workbench, zoom_spot(workbench, action)) for action in zoom_actions()] == [
        "Zoom out, or hold and drag (Ctrl + wheel down)", "Show the whole level (Ctrl + 0)",
        "Zoom in, or hold and drag (Ctrl + wheel up)",
    ]
    return nothing
end

function shouldZoomWithTheButtonsWhileRunning()
    #given
    workbench = tower_workbench()
    size = shown_size(workbench.view)
    start!(workbench)
    advance!(workbench, 0.5)

    #when
    click!(workbench, zoom_spot(workbench, ZOOM_IN))

    #then
    @test is_running(workbench)
    @test shown_size(workbench.view) > size
    return nothing
end

control_tests = [
    shouldUndoStartOverWithRewindRightAfterIt,
    shouldNotUndoStartOverOnceSomethingChanged,
    shouldKeepZoomButtonsOnTheBoardJustBelowTheMinimap,
    shouldMoveZoomButtonsWithTheMinimap,
    shouldKeepZoomButtonsInTheTopRightOfTheBoardWithoutMinimap,
    shouldZoomAroundTheMiddleWithTheButtons,
    shouldGoOnZoomingWhileAZoomButtonIsDraggedUpOrRight,
    shouldZoomOutWhenTheMinusButtonIsDraggedDown,
    shouldShowTheWholeLevelWithTheButton,
    shouldExplainTheZoomButtons,
    shouldZoomWithTheButtonsWhileRunning,
    shouldMakePlayButtonTheBiggest,
    shouldNotLetButtonsOverlap,
    shouldRewindWhenPartIsDraggedAfterEverythingHasStopped,
    shouldRewindWhenPartIsTakenAfterEverythingHasStopped,
    shouldRewindWhenPartIsTurnedAfterEverythingHasStopped,
    shouldGrabSeesawWhereItCameToRest,
    shouldNotRewindWhenClickingBesideTheParts,
    shouldOfferToPlayAgainOnceEverythingHasStopped,
    shouldPlayFromTheBeginningOnceEverythingHasStopped,
    shouldFinishWhenBallRollsOutOfTheWorld,
    shouldNotWaitLongForAnEmptySeesaw,
    shouldMoveOnFromZoomHintOnceZoomedIn,
    shouldKeepActionButtonsReachableWhenZoomedIn,
    shouldOfferTurningForSeesaw,
    shouldTurnSeesawBothWays,
    shouldTurnFurtherByDraggingATurnButton,
    shouldNotTurnSeesawFurtherThanItCanTip,
    shouldStartLevelOverWithEverythingWhereItBegan,
    shouldExplainTheDifferenceBetweenRewindAndStartOver,
    shouldStopGivingAdviceOnceSolved,
    shouldOfferActionsWhenMouseIsOverMovablePart,
    shouldKeepActionsWhileMouseMovesToThem,
    shouldDoTheActionThatIsClicked,
    shouldSayWhichPartsAreFixed,
    shouldHoldStillWhilePaused,
    shouldShowShortcutWhenMouseIsOverPlayButton,
    shouldPlayAndPauseByClickingTheButton,
    shouldExplainTheControlsOneStepAtATime,
]
