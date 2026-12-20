first_quest() = first(first(campaigns()).quests)

function shouldHoldStillWhilePaused()
    #given
    workbench = Workbench(first_quest())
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
    workbench = Workbench(first_quest())

    #then
    @test tooltip(workbench, middle_of(PLAY_BUTTON)) == "Play (SPACE)"

    #when
    start!(workbench)

    #then
    @test tooltip(workbench, middle_of(PLAY_BUTTON)) == "Pause (SPACE)"
    @test tooltip(workbench, middle_of(RESET_BUTTON)) == "Rewind, keep my changes (R)"
    @test tooltip(workbench, Point(450, 300)) == ""
    return nothing
end

function shouldPlayAndPauseByClickingTheButton()
    #given
    workbench = Workbench(first_quest())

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
    workbench = Workbench(first_quest())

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
    workbench = Workbench(last(first(campaigns()).quests))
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
    workbench = Workbench(first_quest())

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
    workbench = Workbench(first_quest())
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
    workbench = Workbench(first_quest())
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
    workbench = Workbench(first_quest())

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
    workbench = Workbench(first_quest())
    _, at = first_seesaw_and_its_middle(workbench)

    #when
    hover!(workbench, to_screen(workbench.view, at))

    #then
    @test [spot.action for spot in action_spots(workbench)] ==
        [TURN_ANTICLOCKWISE, PUT_BACK, TURN_CLOCKWISE]
    return nothing
end

function shouldTurnSeesawBothWays()
    #given
    workbench = Workbench(first_quest())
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
    workbench = Workbench(first_quest())
    seesaw, at = first_seesaw_and_its_middle(workbench)

    #when
    foreach(_ -> turn!(workbench, at, 1), 1:10)

    #then
    @test abs(seesaw.angle) ≈ deg2rad(22.5)
    return nothing
end

function shouldStartLevelOverWithEverythingWhereItBegan()
    #given
    quest = last(first(campaigns()).quests)
    workbench = Workbench(quest)
    take!(workbench, 1, Point(320, 380))
    release!(workbench)
    start!(workbench)

    #when
    click!(workbench, middle_of(START_OVER_BUTTON))

    #then
    @test !is_running(workbench)
    @test length(inventory(workbench)) == length(quest.inventory)
    @test length(visible_parts(workbench).ramps) == length(quest.fixed.ramps)
    return nothing
end

function shouldExplainTheDifferenceBetweenRewindAndStartOver()
    #given
    workbench = Workbench(first_quest())

    #when
    rewind = tooltip(workbench, middle_of(RESET_BUTTON))
    start_over = tooltip(workbench, middle_of(START_OVER_BUTTON))

    #then
    @test rewind == "Rewind, keep my changes (R)"
    @test start_over == "Start level over (BACKSPACE)"
    return nothing
end

function shouldKeepActionButtonsReachableWhenZoomedIn()
    #given
    workbench = Workbench(first_quest())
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
    quest = read_quest("""
        title = "T"
        goal = "G"
        world = [2000, 1200]
        [[hint]]
        until = "zoomed"
        text = "Zoom in"
        """)
    workbench = Workbench(quest)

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

control_tests = [
    shouldMoveOnFromZoomHintOnceZoomedIn,
    shouldKeepActionButtonsReachableWhenZoomedIn,
    shouldOfferTurningForSeesaw,
    shouldTurnSeesawBothWays,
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
