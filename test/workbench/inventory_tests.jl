quest_with_one_spare_ramp() = Quest(
    "Test", "Any goal"; fixed=[Floor(6), Ramp(600, 300, 0, 100)], inventory=["ramp" => Ramp(0, 0, -0.2, 150)]
)

function shouldTakePartFromInventoryAndDragIt()
    #given
    workbench = Workbench(quest_with_one_spare_ramp())

    #when
    take!(workbench, 1, Point(100, 500))
    drag!(workbench, Point(300, 400))
    release!(workbench)

    #then
    @test isempty(inventory(workbench))
    placed = last(visible_parts(workbench).ramps)
    @test (placed.x, placed.y) == (300, 400)
    return nothing
end

function shouldPutHeldPartBackInInventory()
    #given
    workbench = Workbench(quest_with_one_spare_ramp())
    take!(workbench, 1, Point(100, 500))

    #when
    put_back!(workbench)

    #then
    @test length(inventory(workbench)) == 1
    @test length(visible_parts(workbench).ramps) == 1
    return nothing
end

function shouldRewindWhenPartIsTakenWhileRunning()
    #given
    workbench = Workbench(quest_with_one_spare_ramp())
    start!(workbench)

    #when
    take!(workbench, 1, Point(100, 500))

    #then
    @test !is_running(workbench)
    @test isempty(inventory(workbench))
    return nothing
end

function shouldNotMoveFixedParts()
    #given
    workbench = Workbench(quest_with_one_spare_ramp())

    #when
    grab!(workbench, Point(600, 300))
    drag!(workbench, Point(100, 500))
    turn!(workbench, Point(600, 300), 1)

    #then
    fixed = first(visible_parts(workbench).ramps)
    @test (fixed.x, fixed.y, fixed.angle) == (600, 300, 0)
    return nothing
end

function shouldPutPartBackWhenDroppedOutsideTheBoard()
    #given
    workbench = Workbench(quest_with_one_spare_ramp())
    take!(workbench, 1, Point(100, 500))
    release!(workbench)

    #when
    grab!(workbench, Point(100, 500))
    drag!(workbench, Point(1000, 200))
    release!(workbench)

    #then
    @test length(inventory(workbench)) == 1
    return nothing
end

inventory_tests = [
    shouldPutPartBackWhenDroppedOutsideTheBoard,
    shouldTakePartFromInventoryAndDragIt,
    shouldPutHeldPartBackInInventory,
    shouldRewindWhenPartIsTakenWhileRunning,
    shouldNotMoveFixedParts,
]
