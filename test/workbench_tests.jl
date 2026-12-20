# Solved by moving the ramp 60 up and 60 to the left.
first_puzzle() = Part[
    Floor(594),
    Ball(110, 100, 18),
    Ball(60, 60, 12),
    Ramp(230, 220, 0.3, 300),
    Seesaw(480, 480, 0, 240),
    Basket(640, 588, 110, 70),
]

first_ramp(workbench) = first(visible_parts(workbench).ramps)

function shouldDragRampWithTheMouse()
    workbench = Workbench(first_puzzle())

    grab!(workbench, Point(240, 223))
    drag!(workbench, Point(180, 163))
    release!(workbench)
    drag!(workbench, Point(500, 500))

    @test first_ramp(workbench).x ≈ 170
    @test first_ramp(workbench).y ≈ 160
    return nothing
end

function shouldNotGrabEmptySpace()
    workbench = Workbench(first_puzzle())

    grab!(workbench, Point(800, 100))
    drag!(workbench, Point(500, 300))

    @test first_ramp(workbench).x == 230
    return nothing
end

function shouldTurnRampBothWays()
    workbench = Workbench(first_puzzle())

    turn!(workbench, Point(230, 220), 2)
    @test first_ramp(workbench).angle ≈ 0.3 + deg2rad(15)
    turn!(workbench, Point(230, 220), -3)
    @test first_ramp(workbench).angle ≈ 0.3 - deg2rad(7.5)
    return nothing
end

function shouldPutPartsBackAfterStopping()
    workbench = Workbench(first_puzzle())

    start!(workbench)
    advance!(workbench, 2.0)
    @test first(visible_parts(workbench).balls).x > 200
    stop!(workbench)

    @test !is_running(workbench)
    @test first(visible_parts(workbench).balls).x == 110
    return nothing
end

function shouldNotChangePartsWhileRunning()
    workbench = Workbench(first_puzzle())
    start!(workbench)

    grab!(workbench, Point(230, 220))
    drag!(workbench, Point(300, 300))
    turn!(workbench, Point(230, 220), 1)

    @test first_ramp(workbench).x == 230
    @test first_ramp(workbench).angle == 0.3
    return nothing
end

function shouldSolveFirstPuzzleByDraggingTheRamp()
    workbench = Workbench(first_puzzle())
    grab!(workbench, Point(230, 220))
    drag!(workbench, Point(170, 160))
    release!(workbench)

    start!(workbench)
    advance!(workbench, 10.0)

    @test is_solved(workbench)
    @test CHIME in take_sounds!(workbench)
    return nothing
end

workbench_tests = [
    shouldDragRampWithTheMouse,
    shouldNotGrabEmptySpace,
    shouldTurnRampBothWays,
    shouldPutPartsBackAfterStopping,
    shouldNotChangePartsWhileRunning,
    shouldSolveFirstPuzzleByDraggingTheRamp,
]
