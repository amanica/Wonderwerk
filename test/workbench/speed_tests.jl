# A place on the slider: 0 is its left end and 1 its right end.
slider_spot(part) =
    Point(SPEED_SLIDER.x + part * SPEED_SLIDER.width, middle_of(SPEED_SLIDER).y)

function set_speed!(workbench, part)
    click!(workbench, slider_spot(part))
    release!(workbench)
    return nothing
end

function shouldChangeSpeedByDraggingTheSlider()
    #given
    workbench = Workbench(practice_puzzle())
    @test speed(workbench) == 1

    #when
    click!(workbench, slider_spot(0.05))
    explore!(workbench, slider_spot(0.95))

    #then
    @test speed(workbench) == 8

    #when
    explore!(workbench, slider_spot(3) + Point(0, 50))

    #then
    @test speed(workbench) == 8

    #when
    release!(workbench)
    explore!(workbench, slider_spot(0.05))

    #then
    @test speed(workbench) == 8
    return nothing
end

function shouldGoFasterTheFurtherTheSliderIsToTheRight()
    #given
    workbench = Workbench(practice_puzzle())

    #when
    speeds = map(0.05:0.1:0.95) do part
        set_speed!(workbench, part)
        speed(workbench)
    end

    #then
    @test issorted(speeds)
    @test unique(speeds) == [1, 2, 4, 8]
    return nothing
end

function open_game(puzzle)
    game = Game(Adventure("Test", [puzzle]))
    click!(game, middle_of(puzzle_card(1)))
    return game
end

function shouldRunTheSameWayButFaster()
    #given
    usual, fast = open_game(practice_puzzle()), open_game(practice_puzzle())
    set_speed!(fast.workbench, 0.95)
    start!(usual.workbench)
    start!(fast.workbench)

    #when
    foreach(_ -> advance!(usual, FRAME), 1:160)
    foreach(_ -> advance!(fast, FRAME), 1:20)

    #then
    place(game) = [(ball.x, ball.y) for ball in visible_parts(game.workbench).balls]
    @test place(fast) == place(usual)
    return nothing
end

function shouldKeepTheBallInSightAtFullSpeed()
    #given
    game = open_game(tall_puzzle())
    workbench = game.workbench
    zoom!(workbench, 5, middle_of(board(workbench.view)))
    Wonderwerk.carry_out!(workbench, first(workbench.puzzle.solutions))
    set_speed!(workbench, 0.95)
    @test speed(workbench) == 8
    start!(workbench)
    foreach(_ -> advance!(game, FRAME), 1:20)

    #when
    seen = map(1:180) do _
        advance!(game, FRAME)
        in_sight(workbench, only(visible_parts(workbench).balls))
    end

    #then
    @test all(seen)
    return nothing
end

# The player sees the world eight times as fast, but waits in real seconds.
function shouldNotFollowAgainSoonerAtFullSpeed()
    #given
    game = open_game(tall_puzzle())
    workbench = game.workbench
    zoom!(workbench, 5, middle_of(board(workbench.view)))
    set_speed!(workbench, 0.95)
    @test speed(workbench) == 8
    start!(workbench)
    foreach(_ -> advance!(game, FRAME), 1:20)

    #when
    scroll!(workbench, Point(0, -1500))
    corner = workbench.view.corner
    foreach(_ -> advance!(game, FRAME), 1:30)

    #then
    @test workbench.view.corner == corner
    return nothing
end

function shouldNotRewindWhenSpeedChanges()
    #given
    workbench = Workbench(practice_puzzle())
    start!(workbench)
    advance!(workbench, 0.5)

    #when
    set_speed!(workbench, 0.95)

    #then
    @test is_running(workbench)
    @test speed(workbench) == 8
    return nothing
end

function shouldHideTheSlider()
    #given
    shown = workbench_with("")
    hidden = workbench_with("controls = [\"turning\"]")

    #when
    set_speed!(hidden, 0.95)

    #then
    @test tooltip(shown, slider_spot(0.5)) == "Drag to make time go faster"
    @test tooltip(hidden, slider_spot(0.5)) == ""
    @test speed(hidden) == 1
    return nothing
end

function shouldMoveOnFromSpeedHintOnceItGoesFaster()
    #given
    workbench = Workbench(puzzle_with(""; extra="""
        [[hint]]
        until = "sped_up"
        text = "Faster"
        """))

    #when
    set_speed!(workbench, 0.05)

    #then
    @test hint(workbench) == "Faster"

    #when
    set_speed!(workbench, 0.95)

    #then
    @test hint(workbench) == ""
    return nothing
end

speed_tests = [
    shouldChangeSpeedByDraggingTheSlider,
    shouldGoFasterTheFurtherTheSliderIsToTheRight,
    shouldRunTheSameWayButFaster,
    shouldKeepTheBallInSightAtFullSpeed,
    shouldNotFollowAgainSoonerAtFullSpeed,
    shouldNotRewindWhenSpeedChanges,
    shouldHideTheSlider,
    shouldMoveOnFromSpeedHintOnceItGoesFaster,
]
