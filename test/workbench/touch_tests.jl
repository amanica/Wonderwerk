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
    workbench = Workbench(practice_puzzle())
    tap!(workbench, ramp_spot(workbench))
    return workbench
end

function shouldKeepActionsOfTappedPartWhenMouseLeaves()
    #given
    workbench = Workbench(practice_puzzle())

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
    workbench = Workbench(practice_puzzle())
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
    workbench = Workbench(practice_puzzle())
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
    workbench = zoomed_in(tall_puzzle())
    start!(workbench)
    watch!(workbench, 3)
    from = middle_of(board(workbench.view)) + Point(-150, 0)
    before = workbench.view.corner

    #when
    drag_on_screen!(workbench, from, from + Point(0, -100))
    corner = workbench.view.corner
    watch!(workbench, 0.5)

    #then
    @test is_running(workbench)
    @test corner != before
    @test workbench.view.corner == corner
    return nothing
end

# The game looks at the mouse in every frame. A mouse glides to where it is pressed; a finger is
# suddenly there.
function glide_mouse!(workbench, from, to)
    for k in 0:20
        Wonderwerk.sense_finger!(workbench, from + k / 20 * (to - from), false)
    end
    return nothing
end

function press_with_finger!(workbench, at)
    Wonderwerk.sense_finger!(workbench, at, true)
    click!(workbench, at)
    return nothing
end

function lift_finger!(workbench, at)
    Wonderwerk.drop!(workbench, at)
    Wonderwerk.sense_finger!(workbench, at, false)
    hover!(workbench, at)
    return nothing
end

function touch!(workbench, at)
    press_with_finger!(workbench, at)
    lift_finger!(workbench, at)
    return nothing
end

function shouldTellFingerFromMouse()
    #given
    workbench = Workbench(practice_puzzle())
    at = ramp_spot(workbench)
    glide_mouse!(workbench, Point(20, 20), at)

    #when
    Wonderwerk.sense_finger!(workbench, at, true)

    #then
    @test !Wonderwerk.is_finger(workbench)

    #when
    Wonderwerk.sense_finger!(workbench, at, false)
    touch!(workbench, empty_spot(workbench))

    #then
    @test Wonderwerk.is_finger(workbench)

    #when
    touch!(workbench, empty_spot(workbench))

    #then
    @test Wonderwerk.is_finger(workbench)

    #when
    glide_mouse!(workbench, empty_spot(workbench), at)

    #then
    @test !Wonderwerk.is_finger(workbench)
    return nothing
end

function shouldPressRoundButtonWhenFingerLandsBesideIt()
    #given
    workbench = Workbench(practice_puzzle())
    touch!(workbench, ramp_spot(workbench))
    ramp = first(visible_parts(workbench).ramps)
    before = ramp.angle

    #when
    touch!(workbench, spot_of(workbench, TURN_CLOCKWISE) + Point(0, -24))

    #then
    @test ramp.angle ≈ before - deg2rad(7.5)
    return nothing
end

function shouldNotPressRoundButtonWhenMouseIsBesideIt()
    #given
    workbench = tapped_workbench()
    ramp = first(visible_parts(workbench).ramps)
    before = ramp.angle

    #when
    tap!(workbench, spot_of(workbench, TURN_CLOCKWISE) + Point(0, -24))

    #then
    @test ramp.angle == before
    return nothing
end

function shouldPressTheRoundButtonNearestToTheFinger()
    #given
    workbench = Workbench(practice_puzzle())
    touch!(workbench, ramp_spot(workbench))
    ramp = first(visible_parts(workbench).ramps)
    before = ramp.angle
    turning, putting_back = spot_of(workbench, TURN_CLOCKWISE), spot_of(workbench, PUT_BACK)

    #when
    touch!(workbench, turning + 0.48 * (putting_back - turning))

    #then
    @test ramp.angle ≈ before - deg2rad(7.5)
    @test isempty(inventory(workbench))
    return nothing
end

function shouldStretchPlankWhenFingerLandsBesideItsHandle()
    #given
    workbench = Workbench(practice_puzzle())
    touch!(workbench, ramp_spot(workbench))
    ramp = first(visible_parts(workbench).ramps)
    at = last(Wonderwerk.end_handles(workbench)) + Point(15, -13)

    #when
    press_with_finger!(workbench, at)
    move_mouse!(workbench, at + Point(60, 16))
    lift_finger!(workbench, at + Point(60, 16))

    #then
    @test ramp.length == 360
    return nothing
end

# Otherwise a short plank could only be stretched, never moved.
function shouldMovePlankWhenFingerLandsOnItNextToTheHandle()
    #given
    workbench = Workbench(practice_puzzle())
    touch!(workbench, ramp_spot(workbench))
    ramp = first(visible_parts(workbench).ramps)
    _, right = Wonderwerk.ends(ramp)
    at = to_screen(workbench.view, right - 5 * Wonderwerk.direction(ramp.angle))

    #when
    press_with_finger!(workbench, at)
    move_mouse!(workbench, at + Point(60, 0))
    lift_finger!(workbench, at + Point(60, 0))

    #then
    @test ramp.length == 300
    @test ramp.x ≈ 290
    return nothing
end

function shouldMoveOnFromSelectHintOnceAPartIsTapped()
    #given
    puzzle = read_puzzle("""
        title = "T"
        goal = "G"
        [[movable]]
        name = "ramp"
        kind = "ramp"
        at = [230, 380]
        length = 200
        [[hint]]
        until = "selected"
        text = "Click a part"
        """)
    workbench = Workbench(puzzle)
    @test hint(workbench) == "Click a part"

    #when
    tap!(workbench, ramp_spot(workbench))

    #then
    @test hint(workbench) == ""
    return nothing
end

function shouldRewindWhenBackgroundIsTapped()
    for seconds in (1.0, 30.0)
        #given
        workbench = Workbench(practice_puzzle())
        start!(workbench)
        advance!(workbench, seconds)

        #when
        tap!(workbench, empty_spot(workbench))

        #then
        @test workbench.machine === nothing
    end
    return nothing
end

function shouldPlayFromTheStartWhenBackgroundIsTappedTwice()
    for running in (false, true)
        #given
        workbench = Workbench(practice_puzzle())
        running && (start!(workbench); advance!(workbench, 3.0))

        #when
        tap!(workbench, empty_spot(workbench))
        follow!(workbench, 0.2)
        tap!(workbench, empty_spot(workbench))

        #then
        @test Wonderwerk.is_running(workbench)
        @test workbench.machine.steps == 0
    end
    return nothing
end

function shouldNotPlayWhenBackgroundTapsAreFarApartInTime()
    #given
    workbench = Workbench(practice_puzzle())

    #when
    tap!(workbench, empty_spot(workbench))
    follow!(workbench, 1.0)
    tap!(workbench, empty_spot(workbench))

    #then
    @test !Wonderwerk.is_running(workbench)
    return nothing
end

function shouldNotPlayWhenAPartIsTappedTwice()
    #given
    workbench = Workbench(practice_puzzle())

    #when
    tap!(workbench, ramp_spot(workbench))
    tap!(workbench, ramp_spot(workbench))

    #then
    @test !Wonderwerk.is_running(workbench)
    return nothing
end

# Dragging the background looks elsewhere, and the machine runs on.
function shouldNotRewindWhenBackgroundIsDragged()
    #given
    workbench = zoomed_in(tall_puzzle())
    start!(workbench)
    advance!(workbench, 0.5)
    from = middle_of(board(workbench.view))

    #when
    drag_on_screen!(workbench, from, from + Point(0, 100))

    #then
    @test Wonderwerk.is_running(workbench)
    return nothing
end

touch_tests = [
    shouldRewindWhenBackgroundIsTapped,
    shouldNotRewindWhenBackgroundIsDragged,
    shouldPlayFromTheStartWhenBackgroundIsTappedTwice,
    shouldNotPlayWhenBackgroundTapsAreFarApartInTime,
    shouldNotPlayWhenAPartIsTappedTwice,
    shouldMoveOnFromSelectHintOnceAPartIsTapped,
    shouldTellFingerFromMouse,
    shouldPressRoundButtonWhenFingerLandsBesideIt,
    shouldNotPressRoundButtonWhenMouseIsBesideIt,
    shouldPressTheRoundButtonNearestToTheFinger,
    shouldStretchPlankWhenFingerLandsBesideItsHandle,
    shouldMovePlankWhenFingerLandsOnItNextToTheHandle,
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
