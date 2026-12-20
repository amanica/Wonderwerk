first_quest() = first(first(campaigns()).quests)

function shouldHoldStillWhilePaused()
    workbench = Workbench(first_quest())
    start!(workbench)
    advance!(workbench, 1.0)
    before = first(visible_parts(workbench).balls).x

    pause!(workbench)
    advance!(workbench, 1.0)
    @test first(visible_parts(workbench).balls).x == before

    start!(workbench)
    advance!(workbench, 1.0)
    @test first(visible_parts(workbench).balls).x > before
    return nothing
end

function shouldShowShortcutWhenMouseIsOverPlayButton()
    workbench = Workbench(first_quest())

    @test tooltip(workbench, middle_of(PLAY_BUTTON)) == "Play (SPACE)"
    start!(workbench)
    @test tooltip(workbench, middle_of(PLAY_BUTTON)) == "Pause (SPACE)"
    @test tooltip(workbench, middle_of(RESET_BUTTON)) == "Put everything back (R)"
    @test tooltip(workbench, Point(450, 300)) == ""
    return nothing
end

function shouldPlayAndPauseByClickingTheButton()
    workbench = Workbench(first_quest())

    click!(workbench, middle_of(PLAY_BUTTON))
    @test is_running(workbench)
    click!(workbench, middle_of(PLAY_BUTTON))
    @test is_paused(workbench)
    click!(workbench, middle_of(RESET_BUTTON))
    @test !is_running(workbench)
    return nothing
end

function shouldExplainTheControlsOneStepAtATime()
    workbench = Workbench(first_quest())
    @test occursin("Drag", hint(workbench))

    grab!(workbench, Point(230, 220))
    drag!(workbench, Point(200, 190))
    release!(workbench)
    @test occursin("round arrow", hint(workbench))

    turn!(workbench, Point(200, 190), 1)
    @test occursin("SPACE", hint(workbench))

    start!(workbench)
    @test occursin("R ", hint(workbench))
    return nothing
end

function shouldStopGivingAdviceOnceSolved()
    workbench = Workbench(last(first(campaigns()).quests))
    take!(workbench, 1, Point(320, 220))
    start!(workbench)
    @test !isempty(hint(workbench))

    advance!(workbench, 12.0)

    @test is_solved(workbench)
    @test isempty(hint(workbench))
    return nothing
end

spot_of(workbench, action) =
    only(spot.at for spot in action_spots(workbench) if spot.action == action)

function shouldOfferActionsWhenMouseIsOverMovablePart()
    workbench = Workbench(first_quest())

    hover!(workbench, Point(230, 220))
    @test [spot.action for spot in action_spots(workbench)] ==
        [TURN_ANTICLOCKWISE, PUT_BACK, TURN_CLOCKWISE]

    hover!(workbench, Point(480, 480))
    @test [spot.action for spot in action_spots(workbench)] == [PUT_BACK]

    hover!(workbench, Point(110, 100))
    @test isempty(action_spots(workbench))
    return nothing
end

function shouldKeepActionsWhileMouseMovesToThem()
    workbench = Workbench(first_quest())
    hover!(workbench, Point(230, 220))
    target = spot_of(workbench, TURN_CLOCKWISE)

    for k in 0:10
        hover!(workbench, Point(230, 220) + k / 10 * (target - Point(230, 220)))
    end

    @test length(action_spots(workbench)) == 3
    return nothing
end

function shouldDoTheActionThatIsClicked()
    workbench = Workbench(first_quest())
    hover!(workbench, Point(230, 220))

    click!(workbench, spot_of(workbench, TURN_CLOCKWISE))
    @test first(visible_parts(workbench).ramps).angle ≈ deg2rad(22.5)

    click!(workbench, spot_of(workbench, PUT_BACK))
    @test isempty(visible_parts(workbench).ramps)
    @test length(inventory(workbench)) == 1
    return nothing
end

function shouldSayWhichPartsAreFixed()
    workbench = Workbench(first_quest())

    @test tooltip(workbench, Point(110, 100)) == "Fixed in place"
    @test tooltip(workbench, Point(230, 220)) == ""
    return nothing
end

control_tests = [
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
