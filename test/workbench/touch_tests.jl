# What the game does in every frame with the mouse at `at`. A finger moves the mouse too.
function move_mouse!(workbench, at)
    explore!(workbench, at)
    drag!(workbench, to_world(workbench.view, at))
    hover!(workbench, at)
    return nothing
end

function drag_on_screen!(workbench, from, to)
    click!(workbench, from)
    move_mouse!(workbench, from)
    move_mouse!(workbench, to)
    Wonderwerk.drop!(workbench, to)
    hover!(workbench, to)
    return nothing
end

tap!(workbench, at) = drag_on_screen!(workbench, at, at)

ramp_spot(workbench) = to_screen(workbench.view, Point(230, 380))
empty_spot(workbench) = to_screen(workbench.view, Point(800, 500))

function tapped_workbench()
    workbench = Workbench(first_quest())
    tap!(workbench, ramp_spot(workbench))
    return workbench
end

function shouldKeepActionsOfTappedPartWhenMouseLeaves()
    #given
    workbench = Workbench(first_quest())

    #when
    tap!(workbench, ramp_spot(workbench))
    move_mouse!(workbench, empty_spot(workbench))

    #then
    @test length(action_spots(workbench)) == 3
    return nothing
end

function shouldDeselectWhenEmptySpaceIsTapped()
    #given
    workbench = tapped_workbench()
    move_mouse!(workbench, empty_spot(workbench))
    @test length(action_spots(workbench)) == 3

    #when
    tap!(workbench, empty_spot(workbench))

    #then
    @test isempty(action_spots(workbench))
    return nothing
end

function shouldSelectTheOtherPartWhenThatIsTapped()
    #given
    workbench = tapped_workbench()
    _, place = first_seesaw_and_its_middle(workbench)
    at = to_screen(workbench.view, place)

    #when
    tap!(workbench, at)
    offered = [spot.at for spot in action_spots(workbench)]
    move_mouse!(workbench, empty_spot(workbench))

    #then
    @test length(offered) == 3
    @test [spot.at for spot in action_spots(workbench)] == offered
    return nothing
end

function shouldShowActionsOfPartUnderTheMouseBeforeThoseOfTheSelectedPart()
    #given
    workbench = tapped_workbench()
    offered = [spot.at for spot in action_spots(workbench)]
    _, place = first_seesaw_and_its_middle(workbench)

    #when
    move_mouse!(workbench, to_screen(workbench.view, place))

    #then
    @test [spot.at for spot in action_spots(workbench)] != offered

    #when
    move_mouse!(workbench, empty_spot(workbench))

    #then
    @test [spot.at for spot in action_spots(workbench)] == offered
    return nothing
end

function shouldKeepPartSelectedAfterTurningIt()
    #given
    workbench = tapped_workbench()
    ramp = first(visible_parts(workbench).ramps)
    before = ramp.angle

    #when
    tap!(workbench, spot_of(workbench, TURN_CLOCKWISE))
    move_mouse!(workbench, empty_spot(workbench))

    #then
    @test ramp.angle ≈ before - deg2rad(7.5)
    @test length(action_spots(workbench)) == 3
    return nothing
end

function shouldDeselectWhenMachineStarts()
    #given
    workbench = tapped_workbench()
    move_mouse!(workbench, empty_spot(workbench))
    @test length(action_spots(workbench)) == 3

    #when
    start!(workbench)

    #then
    @test isempty(action_spots(workbench))
    return nothing
end

function shouldNotRewindWhenPartIsOnlyTapped()
    #given
    workbench = Workbench(first_quest())
    start!(workbench)
    advance!(workbench, 0.5)

    #when
    tap!(workbench, ramp_spot(workbench))

    #then
    @test is_running(workbench)
    return nothing
end

# A finger never stays exactly in place.
function shouldTakeShakyTapForTap()
    #given
    workbench = Workbench(first_quest())
    start!(workbench)
    from = ramp_spot(workbench)

    #when
    drag_on_screen!(workbench, from, from + Point(3, -2))

    #then
    @test is_running(workbench)
    @test first(visible_parts(workbench).ramps).x == 230
    return nothing
end

function shouldScrollWhenEmptySpaceIsDragged()
    #given
    workbench = workbench_with_bars()
    from = middle_of(board(workbench.view))
    to = from + Point(40, 30)
    place = to_world(workbench.view, from)

    #when
    drag_on_screen!(workbench, from, to)

    #then
    @test distance(to_world(workbench.view, to), place) < 1e-6

    #when
    corner = workbench.view.corner
    move_mouse!(workbench, from)

    #then
    @test workbench.view.corner == corner
    return nothing
end

function shouldKeepPartSelectedWhenEmptySpaceIsDragged()
    #given
    workbench = tapped_workbench()
    from = empty_spot(workbench)

    #when
    drag_on_screen!(workbench, from, from + Point(0, 60))

    #then
    @test length(action_spots(workbench)) == 3
    return nothing
end

function shouldStopFollowingButNotRewindWhenEmptySpaceIsDragged()
    #given
    workbench = zoomed_in(tall_quest())
    start!(workbench)
    watch!(workbench, 3)
    from = middle_of(board(workbench.view)) + Point(-150, 0)
    before = workbench.view.corner

    #when
    drag_on_screen!(workbench, from, from + Point(0, -100))
    corner = workbench.view.corner
    watch!(workbench, 2)

    #then
    @test is_running(workbench)
    @test corner != before
    @test workbench.view.corner == corner
    return nothing
end

touch_tests = [
    shouldKeepActionsOfTappedPartWhenMouseLeaves,
    shouldDeselectWhenEmptySpaceIsTapped,
    shouldSelectTheOtherPartWhenThatIsTapped,
    shouldShowActionsOfPartUnderTheMouseBeforeThoseOfTheSelectedPart,
    shouldKeepPartSelectedAfterTurningIt,
    shouldDeselectWhenMachineStarts,
    shouldNotRewindWhenPartIsOnlyTapped,
    shouldTakeShakyTapForTap,
    shouldScrollWhenEmptySpaceIsDragged,
    shouldKeepPartSelectedWhenEmptySpaceIsDragged,
    shouldStopFollowingButNotRewindWhenEmptySpaceIsDragged,
]
