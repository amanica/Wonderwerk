const FRAME = 1 / 60

function tall_puzzle()
    return only(q for q in first(adventures()).puzzles if q.title == "The long way down")
end

function zoomed_in(puzzle)
    workbench = Workbench(puzzle)
    fit!(workbench.view)
    zoom!(workbench, 5, middle_of(board(workbench.view)))
    return workbench
end

# Plays on like the screen does, and calls `look` after each frame.
function watch!(look, workbench, seconds)
    for _ in 1:round(Int, seconds / FRAME)
        advance!(workbench, FRAME)
        follow!(workbench, FRAME)
        look()
    end
    return nothing
end
watch!(workbench, seconds) = watch!(() -> nothing, workbench, seconds)

in_sight(workbench, ball) =
    Wonderwerk.contains(board(workbench.view), to_screen(workbench.view, Point(ball.x, ball.y)))

function shouldKeepTheMovingBallInSight()
    #given
    workbench = zoomed_in(tall_puzzle())
    ball() = only(visible_parts(workbench).balls)
    @test !in_sight(workbench, ball())

    #when
    start!(workbench)
    watch!(workbench, 2.5)
    seen = Bool[]
    watch!(() -> push!(seen, in_sight(workbench, ball())), workbench, 10)

    #then
    @test all(seen)
    return nothing
end

# On the screen: never far in one frame, and never a sudden change of speed.
function shouldFollowSmoothly()
    #given
    workbench = zoomed_in(tall_puzzle())
    corners = [workbench.view.corner]

    #when
    start!(workbench)
    watch!(() -> push!(corners, workbench.view.corner), workbench, 12)

    #then
    steps = workbench.view.zoom * diff(corners)
    still = Point(0, 0)
    @test maximum(step -> distance(step, still), steps) < 60
    @test maximum(distance.(steps[2:end], steps[1:(end - 1)])) < 10
    return nothing
end

function shouldNotScrollWhenTheWholeLevelIsInSight()
    #given
    workbench = Workbench(tall_puzzle())
    fit!(workbench.view)
    corner = workbench.view.corner

    #when
    start!(workbench)
    watch!(workbench, 5)

    #then
    @test workbench.view.corner == corner
    return nothing
end

function shouldNotFollowWhilePaused()
    #given
    workbench = zoomed_in(tall_puzzle())
    start!(workbench)
    watch!(workbench, 0.5)
    pause!(workbench)
    corner = workbench.view.corner

    #when
    watch!(workbench, 1)

    #then
    @test workbench.view.corner == corner
    return nothing
end

function shouldStopFollowingWhenPlayerScrolls()
    #given
    workbench = zoomed_in(tall_puzzle())
    start!(workbench)
    watch!(workbench, 3)

    #when
    scroll!(workbench, Point(0, -2000))
    corner = workbench.view.corner
    watch!(workbench, 0.5)

    #then
    @test workbench.view.corner == corner

    #when
    pause!(workbench)
    start!(workbench)
    watch!(workbench, 2)

    #then
    @test workbench.view.corner != corner
    return nothing
end

# One ball lands at once on the far left; the other rolls for long on the far right.
function shouldGoToAnotherBallWhenTheFirstOneStops()
    #given
    puzzle = Puzzle(
        "T",
        "G";
        world=Point(4000, 1200),
        fixed=[Floor(6), Ball(200, 40, 18), Ball(3000, 900, 18), Ramp(3300, 700, -0.1, 800)],
    )
    workbench = zoomed_in(puzzle)

    #when
    start!(workbench)
    watch!(workbench, 3)

    #then
    first_one, second_one = visible_parts(workbench).balls
    @test !in_sight(workbench, first_one)
    @test in_sight(workbench, second_one)
    return nothing
end

# The screen passes on the wheel in every frame, also when nobody touches it.
function shouldKeepFollowingWhileTheWheelIsNotTouched()
    for sideways in (false, true)
        #given
        workbench = zoomed_in(tall_puzzle())
        view = workbench.view
        start!(workbench)

        #when
        for _ in 1:round(Int, 3 / FRAME)
            scroll!(workbench, 1 / view.zoom * wheel_scroll(view, Point(0, 0), sideways))
            watch!(workbench, FRAME)
        end

        #then
        @test in_sight(workbench, only(visible_parts(workbench).balls))
    end
    return nothing
end

# A ball that slowly rolls away from the middle of the board, at the usual size.
function shouldEaseIntoMotionAsTheBallLeavesTheMiddle()
    #given
    puzzle = Puzzle(
        "T",
        "G";
        world=Point(4000, 2000),
        fixed=[Floor(6), Ball(1502, 1042, 18), Ramp(1800, 974, deg2rad(-8.4), 1400)],
    )
    workbench = Workbench(puzzle)
    view = workbench.view
    middle = middle_of(board(view))
    scroll!(view, Point(1502, 1042) - to_world(view, middle))
    start = view.corner.x
    off_center, moved = Float64[], Float64[]

    #when
    start!(workbench)
    watch!(workbench, 4) do
        ball = only(visible_parts(workbench).balls)
        push!(off_center, to_screen(view, Point(ball.x, ball.y)).x - middle.x)
        push!(moved, view.corner.x - start)
    end

    #then
    # It is on its way well before the ball is near the edge, and then keeps up.
    @test moved[findfirst(>(90), off_center)] > 5
    @test last(off_center) < 150
    # But it starts almost unnoticed.
    @test moved[findfirst(>(20), off_center)] < 1
    @test maximum(abs, diff(diff(moved))) < 0.1
    return nothing
end

# The tower while it is solved, at this many times the zoom at which it fits.
function watch_tower(look, zoom)
    workbench = Workbench(tall_puzzle())
    fit!(workbench.view)
    Wonderwerk.carry_out!(workbench, first(workbench.puzzle.solutions))
    zoom!(workbench, zoom, middle_of(board(workbench.view)))
    start!(workbench)
    # First the view has to get to the ball.
    watch!(workbench, 2.5)
    watch!(() -> look(workbench), workbench, 28)
    return nothing
end

# Like a drone: the speed changes little from frame to frame, and so does the push behind it.
function shouldFlyWithoutJolts()
    for zoom in (5, 8, 12)
        #given
        corners = Point[]

        #when
        watch_tower(workbench -> push!(corners, workbench.view.zoom * workbench.view.corner), zoom)

        #then
        pushes = diff(diff(corners))
        still = Point(0, 0)
        @test maximum(push -> distance(push, still), pushes) < 2
        @test maximum(jolt -> distance(jolt, still), diff(pushes)) < 1
    end
    return nothing
end

function shouldNotLoseTheBallWhenZoomedInFurther()
    for zoom in (5, 8, 12)
        #given
        seen = Bool[]

        #when
        watch_tower(zoom) do workbench
            push!(seen, in_sight(workbench, only(visible_parts(workbench).balls)))
        end

        #then
        @test all(seen)
    end
    return nothing
end

function followed_and_scrolled_away()
    workbench = zoomed_in(tall_puzzle())
    start!(workbench)
    watch!(workbench, 3)
    scroll!(workbench, Point(0, -1500))
    return workbench
end

function shouldFollowAgainAfterASecondWithoutInput()
    #given
    workbench = followed_and_scrolled_away()
    ball() = only(visible_parts(workbench).balls)
    @test !in_sight(workbench, ball())
    corner = workbench.view.corner

    #when
    watch!(workbench, 7)
    seen = Bool[]
    watch!(() -> push!(seen, in_sight(workbench, ball())), workbench, 5)

    #then
    @test workbench.view.corner != corner
    @test all(seen)
    return nothing
end

function shouldStartFollowingAgainSlowly()
    #given
    workbench = followed_and_scrolled_away()
    view = workbench.view
    corners = [view.corner]

    #when
    watch!(() -> push!(corners, view.corner), workbench, 6)

    #then
    steps = [view.zoom * distance(a, b) for (a, b) in zip(corners, corners[2:end])]
    start = findfirst(>(0), steps)
    @test start !== nothing
    @test start !== nothing && sum(steps[start:(start + 15)]) < 25
    @test maximum(abs, diff(steps)) < 2
    return nothing
end

# Holding the mouse button down keeps the view still, however long it takes.
function shouldNotFollowWhileTheMouseIsUsed()
    for (is_down, speed) in ((true, 3), (true, 0))
        #given
        workbench = zoomed_in(tall_puzzle())
        start!(workbench)
        watch!(workbench, 3)
        use_mouse!(frame) =
            Wonderwerk.sense_finger!(workbench, Point(300 + speed * (frame % 40), 300), is_down)
        use_mouse!(0)
        use_mouse!(1)
        corner = workbench.view.corner

        #when
        for frame in 2:round(Int, 2 / FRAME)
            use_mouse!(frame)
            watch!(workbench, FRAME)
        end

        #then
        @test workbench.view.corner == corner
    end
    return nothing
end

# Where nothing is to be pointed at.
move_over_nothing!(workbench, frame) = Wonderwerk.sense_finger!(workbench, Point(20 + 3 * (frame % 40), 300), false)

function shouldKeepFollowingWhileTheMouseOnlyMoves()
    #given
    workbench = zoomed_in(tall_puzzle())
    start!(workbench)
    watch!(workbench, 3)
    corner = workbench.view.corner

    #when
    for frame in 1:round(Int, 1 / FRAME)
        move_over_nothing!(workbench, frame)
        watch!(workbench, FRAME)
    end

    #then
    @test workbench.view.corner != corner
    return nothing
end

function shouldWaitAMomentAfterTheMouseWentOverSomething()
    #given
    workbench = zoomed_in(tall_puzzle())
    start!(workbench)
    watch!(workbench, 3)
    button = middle_of(zoom_button(workbench.view, SHOW_ALL))

    #when
    Wonderwerk.sense_finger!(workbench, button, false)
    Wonderwerk.sense_finger!(workbench, button + Point(2, 0), false)
    move_over_nothing!(workbench, 0)
    corner = workbench.view.corner
    watch!(workbench, 0.4)
    still = workbench.view.corner

    #then
    @test still == corner

    #when
    watch!(workbench, 1)

    #then
    @test workbench.view.corner != still
    return nothing
end

# Press, move and let go as a hand does it, from `from` to `to`.
function use_mouse!(workbench, from, to)
    Wonderwerk.sense_finger!(workbench, from, false)
    Wonderwerk.sense_finger!(workbench, from, true)
    click!(workbench, from)
    for k in 1:5
        at = from + k / 5 * (to - from)
        Wonderwerk.sense_finger!(workbench, at, true)
        drag!(workbench, at)
        explore!(workbench, at)
    end
    Wonderwerk.sense_finger!(workbench, to, false)
    release!(workbench)
    return nothing
end

function shouldKeepFollowingAfterLookingAtTheMinimap()
    for drag in (Point(0, 0), Point(0, 30))
        #given
        workbench = zoomed_in(tall_puzzle())
        start!(workbench)
        watch!(workbench, 3)
        on_map = middle_of(minimap_area(workbench.view))

        #when
        use_mouse!(workbench, on_map, on_map + drag)
        corner = workbench.view.corner
        watch!(workbench, 0.3)

        #then
        @test workbench.view.corner != corner
    end
    return nothing
end

function shouldLookWhereTheMinimapIsHeldUntilLetGo()
    #given
    workbench = zoomed_in(tall_puzzle())
    start!(workbench)
    watch!(workbench, 3)
    on_map = middle_of(minimap_area(workbench.view))
    Wonderwerk.sense_finger!(workbench, on_map, false)
    Wonderwerk.sense_finger!(workbench, on_map, true)
    click!(workbench, on_map)
    held = workbench.view.corner

    #when
    for _ in 1:round(Int, 1 / FRAME)
        Wonderwerk.sense_finger!(workbench, on_map, true)
        explore!(workbench, on_map)
        watch!(workbench, FRAME)
    end

    #then
    @test workbench.view.corner == held

    #when
    Wonderwerk.sense_finger!(workbench, on_map, false)
    release!(workbench)
    watch!(workbench, 0.2)

    #then
    @test workbench.view.corner != held
    return nothing
end

function shouldKeepFollowingWhileThePanelIsUsed()
    #given
    workbench = zoomed_in(tall_puzzle())
    start!(workbench)
    watch!(workbench, 3)
    slider = from_panel(workbench, middle_of(SPEED_SLIDER))
    corner = workbench.view.corner

    #when
    use_mouse!(workbench, slider - Point(30, 0), slider + Point(20, 0))
    watch!(workbench, 0.2)

    #then
    @test speed(workbench) > 1
    @test workbench.view.corner != corner
    return nothing
end

function shouldKeepFollowingAfterTheMinimapWasMoved()
    #given
    workbench = zoomed_in(tall_puzzle())
    start!(workbench)
    watch!(workbench, 3)
    area = map_panel(workbench.view)
    border = Point(area.x + 3, area.y + 3)

    #when
    use_mouse!(workbench, border, border - Point(100, 50))
    corner = workbench.view.corner
    watch!(workbench, 0.3)

    #then
    @test map_panel(workbench.view) != area
    @test workbench.view.corner != corner
    return nothing
end

function shouldNotFollowRightAfterZooming()
    #given
    workbench = zoomed_in(tall_puzzle())
    start!(workbench)
    watch!(workbench, 3)

    #when
    zoom!(workbench, 1.5, middle_of(board(workbench.view)))
    corner = workbench.view.corner
    watch!(workbench, 0.4)

    #then
    @test workbench.view.corner == corner
    return nothing
end

# The click on the play button is not a wish to look elsewhere.
function shouldFollowAtOnceWhenPlayIsClicked()
    #given
    workbench = zoomed_in(tall_puzzle())
    corner = workbench.view.corner
    at = middle_of(PLAY_BUTTON)
    Wonderwerk.sense_finger!(workbench, at, false)

    #when
    Wonderwerk.sense_finger!(workbench, at, true)
    click!(workbench, at)
    for is_down in (true, true, true, false, false, false)
        Wonderwerk.sense_finger!(workbench, at, is_down)
        watch!(workbench, FRAME)
    end

    #then
    @test workbench.view.corner != corner
    return nothing
end

# A hand that clicks moves the mouse a little; that is no wish to look elsewhere either.
function shouldFollowAtOnceWhenTheMouseTremblesOnThePlayButton()
    #given
    workbench = zoomed_in(tall_puzzle())
    corner = workbench.view.corner
    at = middle_of(PLAY_BUTTON)
    Wonderwerk.sense_finger!(workbench, at, false)

    #when
    Wonderwerk.sense_finger!(workbench, at + Point(1, 0), true)
    click!(workbench, at + Point(1, 0))
    for (frame, is_down) in enumerate((true, true, false, false, false, false, false, false))
        Wonderwerk.sense_finger!(workbench, at + Point(isodd(frame) ? 3 : -2, frame), is_down)
        watch!(workbench, FRAME)
    end

    #then
    @test workbench.view.corner != corner
    return nothing
end

following_tests = [
    shouldFollowAtOnceWhenTheMouseTremblesOnThePlayButton,
    shouldFollowAtOnceWhenPlayIsClicked,
    shouldFollowAgainAfterASecondWithoutInput,
    shouldStartFollowingAgainSlowly,
    shouldNotFollowWhileTheMouseIsUsed,
    shouldKeepFollowingWhileTheMouseOnlyMoves,
    shouldWaitAMomentAfterTheMouseWentOverSomething,
    shouldKeepFollowingAfterLookingAtTheMinimap,
    shouldLookWhereTheMinimapIsHeldUntilLetGo,
    shouldKeepFollowingWhileThePanelIsUsed,
    shouldKeepFollowingAfterTheMinimapWasMoved,
    shouldNotFollowRightAfterZooming,
    shouldEaseIntoMotionAsTheBallLeavesTheMiddle,
    shouldFlyWithoutJolts,
    shouldNotLoseTheBallWhenZoomedInFurther,
    shouldKeepFollowingWhileTheWheelIsNotTouched,
    shouldKeepTheMovingBallInSight,
    shouldFollowSmoothly,
    shouldNotScrollWhenTheWholeLevelIsInSight,
    shouldNotFollowWhilePaused,
    shouldStopFollowingWhenPlayerScrolls,
    shouldGoToAnotherBallWhenTheFirstOneStops,
]
