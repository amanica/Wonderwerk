quest_with_one_spare_ramp() = Quest(
    "Test", "Any goal"; fixed=[Floor(594), Ramp(600, 300, 0, 100)], inventory=["ramp" => Ramp(0, 0, 0.2, 150)]
)

function shouldTakePartFromInventoryAndDragIt()
    workbench = Workbench(quest_with_one_spare_ramp())

    take!(workbench, 1, Point(100, 100))
    drag!(workbench, Point(300, 200))
    release!(workbench)

    @test isempty(inventory(workbench))
    placed = last(visible_parts(workbench).ramps)
    @test (placed.x, placed.y) == (300, 200)
    return nothing
end

function shouldPutHeldPartBackInInventory()
    workbench = Workbench(quest_with_one_spare_ramp())
    take!(workbench, 1, Point(100, 100))

    put_back!(workbench)

    @test length(inventory(workbench)) == 1
    @test length(visible_parts(workbench).ramps) == 1
    return nothing
end

function shouldNotTakePartsWhileRunning()
    workbench = Workbench(quest_with_one_spare_ramp())
    start!(workbench)

    take!(workbench, 1, Point(100, 100))

    @test length(inventory(workbench)) == 1
    return nothing
end

function shouldNotMoveFixedParts()
    workbench = Workbench(quest_with_one_spare_ramp())

    grab!(workbench, Point(600, 300))
    drag!(workbench, Point(100, 100))
    turn!(workbench, Point(600, 300), 1)

    fixed = first(visible_parts(workbench).ramps)
    @test (fixed.x, fixed.y, fixed.angle) == (600, 300, 0)
    return nothing
end

function shouldPutPartBackWhenDroppedOutsideTheBoard()
    workbench = Workbench(quest_with_one_spare_ramp())
    take!(workbench, 1, Point(100, 100))
    release!(workbench)

    grab!(workbench, Point(100, 100))
    drag!(workbench, Point(1000, 400))
    release!(workbench)

    @test length(inventory(workbench)) == 1
    return nothing
end

inventory_tests = [
    shouldPutPartBackWhenDroppedOutsideTheBoard,
    shouldTakePartFromInventoryAndDragIt,
    shouldPutHeldPartBackInInventory,
    shouldNotTakePartsWhileRunning,
    shouldNotMoveFixedParts,
]
