# Solved by moving the ramp 60 up and 60 to the left.
first_puzzle() = Part[
    Floor(6),
    Ball(110, 500, 18),
    Ball(60, 540, 12),
    Ramp(230, 380, -0.3, 300),
    Seesaw(480, 120, 0, 240),
    Basket(640, 12, 110, 70),
]

first_ramp(workbench) = first(visible_parts(workbench).ramps)

function shouldDragRampWithTheMouse()
    #given
    workbench = Workbench(first_puzzle())

    #when
    grab!(workbench, Point(240, 377))
    drag!(workbench, Point(180, 437))
    release!(workbench)
    drag!(workbench, Point(500, 100))

    #then
    @test first_ramp(workbench).x ≈ 170
    @test first_ramp(workbench).y ≈ 440
    return nothing
end

function shouldNotGrabEmptySpace()
    #given
    workbench = Workbench(first_puzzle())

    #when
    grab!(workbench, Point(800, 500))
    drag!(workbench, Point(500, 300))

    #then
    @test first_ramp(workbench).x == 230
    return nothing
end

function shouldTurnRampBothWays()
    #given
    workbench = Workbench(first_puzzle())

    #when
    turn!(workbench, Point(230, 380), 2)

    #then
    @test first_ramp(workbench).angle ≈ -0.3 - deg2rad(15)

    #when
    turn!(workbench, Point(230, 380), -3)

    #then
    @test first_ramp(workbench).angle ≈ -0.3 + deg2rad(7.5)
    return nothing
end

function shouldPutPartsBackAfterStopping()
    #given
    workbench = Workbench(first_puzzle())
    start!(workbench)
    advance!(workbench, 2.0)
    @test first(visible_parts(workbench).balls).x > 200

    #when
    stop!(workbench)

    #then
    @test !is_running(workbench)
    @test first(visible_parts(workbench).balls).x == 110
    return nothing
end

function shouldRewindWhenPartIsMovedWhileRunning()
    #given
    workbench = Workbench(first_puzzle())
    start!(workbench)
    advance!(workbench, 1.0)

    #when
    grab!(workbench, Point(230, 380))
    drag!(workbench, Point(300, 300))

    #then
    @test !is_running(workbench)
    @test first_ramp(workbench).x == 300
    @test first(visible_parts(workbench).balls).x == 110
    return nothing
end

function shouldRewindWhenPartIsMovedWhilePaused()
    #given
    workbench = Workbench(first_puzzle())
    start!(workbench)
    advance!(workbench, 1.0)
    pause!(workbench)

    #when
    grab!(workbench, Point(230, 380))
    drag!(workbench, Point(300, 300))

    #then
    @test !is_running(workbench)
    @test !is_paused(workbench)
    @test first_ramp(workbench).x == 300
    return nothing
end

function shouldRewindWhenPartIsTurnedWhileRunning()
    #given
    workbench = Workbench(first_puzzle())
    start!(workbench)
    advance!(workbench, 1.0)

    #when
    turn!(workbench, Point(230, 380), 1)

    #then
    @test !is_running(workbench)
    @test first_ramp(workbench).angle ≈ -0.3 - deg2rad(7.5)
    return nothing
end

function shouldKeepRunningWhenNoPartIsGrabbed()
    #given
    workbench = Workbench(first_puzzle())
    start!(workbench)
    advance!(workbench, 1.0)

    #when
    grab!(workbench, Point(800, 500))

    #then
    @test is_running(workbench)
    return nothing
end

function shouldSolveFirstPuzzleByDraggingTheRamp()
    #given
    workbench = Workbench(first_puzzle())
    grab!(workbench, Point(230, 380))
    drag!(workbench, Point(170, 440))
    release!(workbench)

    #when
    start!(workbench)
    advance!(workbench, 10.0)

    #then
    @test is_solved(workbench)
    @test CHIME in take_sounds!(workbench)
    return nothing
end

arranging_tests = [
    shouldDragRampWithTheMouse,
    shouldNotGrabEmptySpace,
    shouldTurnRampBothWays,
    shouldPutPartsBackAfterStopping,
    shouldRewindWhenPartIsMovedWhileRunning,
    shouldRewindWhenPartIsMovedWhilePaused,
    shouldRewindWhenPartIsTurnedWhileRunning,
    shouldKeepRunningWhenNoPartIsGrabbed,
    shouldSolveFirstPuzzleByDraggingTheRamp,
]
