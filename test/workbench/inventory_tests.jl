puzzle_with_one_spare_ramp() = Puzzle(
    "Test", "Any goal"; fixed=[Floor(6), Ramp(600, 300, 0, 100)], inventory=["ramp" => Ramp(0, 0, -0.2, 150)]
)

function shouldTakePartFromInventoryAndDragIt()
    #given
    workbench = Workbench(puzzle_with_one_spare_ramp())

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
    workbench = Workbench(puzzle_with_one_spare_ramp())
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
    workbench = Workbench(puzzle_with_one_spare_ramp())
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
    workbench = Workbench(puzzle_with_one_spare_ramp())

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
    workbench = Workbench(puzzle_with_one_spare_ramp())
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

puzzle_with_many_spares() = Puzzle(
    "Test",
    "Any goal";
    fixed=[Floor(6)],
    inventory=[
        "a" => Ramp(0, 0, 0, 160),
        "s" => Seesaw(0, 0, 0, 240),
        "b" => Ramp(0, 0, 0, 300),
        "ball" => Ball(0, 0, 18),
    ],
)
contents(workbench) = [typeof(box.part) => box.count for box in inventory_boxes(workbench)]
bottom_of(area) = area.y + area.height

# Takes a part from its box and holds it above the board.
function click_box!(workbench, kind)
    box = only(box for box in shown_boxes(workbench) if box.part isa kind)
    click!(workbench, middle_of(box.area))
    drag!(workbench, Point(400, 300))
    return nothing
end

function shouldShowEachKindOnceWithItsNumber()
    #given
    workbench = Workbench(puzzle_with_many_spares())

    #then
    @test contents(workbench) == [Ramp => 2, Seesaw => 1, Ball => 1]
    return nothing
end

function shouldShowHalfBricksApartFromWholeOnes()
    #given
    half() = Brick(0, 0, 0, 40)
    inventory = ["a" => Brick(0, 0, 0), "b" => half(), "c" => Brick(0, 0, 0), "d" => half()]
    workbench = Workbench(Puzzle("T", "G"; fixed=[Floor(6)], inventory))

    #when
    boxes = shown_boxes(workbench)

    #then
    @test [(box.part.length, box.count) for box in boxes] == [(80, 2), (40, 2)]
    return nothing
end

function shouldTakeOneOfItsKindAtATime()
    #given
    workbench = Workbench(puzzle_with_many_spares())

    #when
    click_box!(workbench, Ramp)
    release!(workbench)

    #then
    @test contents(workbench) == [Ramp => 1, Seesaw => 1, Ball => 1]

    #when
    click_box!(workbench, Ramp)
    release!(workbench)

    #then
    @test contents(workbench) == [Seesaw => 1, Ball => 1]
    return nothing
end

# Last in, first out, so that taking a part back undoes putting it away.
function shouldGiveBackThePartThatWasPutAwayLast()
    #given
    workbench = Workbench(puzzle_with_many_spares())
    take!(workbench, 1, Point(400, 300))
    release!(workbench)
    turn!(workbench, Point(400, 300), 3)

    #when
    grab!(workbench, Point(400, 300))
    put_back!(workbench)
    click_box!(workbench, Ramp)

    #then
    ramp = only(visible_parts(workbench).ramps)
    @test ramp.length == 160
    @test ramp.angle ≈ -deg2rad(22.5)
    return nothing
end

# Three kinds of parts, in a window too short for them all, with the whole level in sight.
function crowded_workbench()
    workbench = Workbench(puzzle_with_many_spares())
    resize!(workbench.view, 1020, 500)
    fit!(workbench.view)
    return workbench
end
shown_kinds(workbench) = [typeof(box.part) for box in shown_boxes(workbench)]

function shouldShowEveryInventoryBoxOneBelowTheOther()
    #given
    workbench = crowded_workbench()

    #when
    boxes = shown_boxes(workbench)

    #then
    @test shown_kinds(workbench) == [Ramp, Seesaw, Ball]
    @test all(k -> boxes[k + 1].area.y > bottom_of(boxes[k].area), 1:(length(boxes) - 1))
    return nothing
end

function shouldScrollThePanelDownToTheRestOfTheInventory()
    #given
    workbench = crowded_workbench()
    view = workbench.view
    @test bottom_of(last(shown_boxes(workbench)).area) > view.height

    #when
    scroll_panel!(workbench, 999)

    #then
    @test bottom_of(last(shown_boxes(workbench)).area) <= view.height

    #when
    scroll_panel!(workbench, -999)

    #then
    @test panel_scroll(workbench) == 0
    return nothing
end

function shouldTakePartFromTheScrolledPanel()
    #given
    workbench = crowded_workbench()
    scroll_panel!(workbench, 999)

    #when
    click_box!(workbench, Ball)
    release!(workbench)

    #then
    @test length(visible_parts(workbench).balls) == 1
    return nothing
end

function shouldPressPanelButtonsWhereTheScrollLeftThem()
    #given
    workbench = crowded_workbench()
    view = workbench.view
    scroll_panel!(workbench, 50)

    #when
    click!(workbench, from_panel(workbench, middle_of(PLAY_BUTTON)))

    #then
    @test is_running(workbench)
    return nothing
end

function shouldNotScrollThePanelWhenItFits()
    #given
    workbench = crowded_workbench()
    scroll_panel!(workbench, 999)

    #when
    resize!(workbench.view, 1890, 1052)

    #then
    @test panel_scroll(workbench) == 0
    return nothing
end

# Long words above the buttons push them, and the inventory, down; the close button stays at the top.
function shouldMoveButtonsBelowLongWords()
    #given
    workbench = crowded_workbench()
    view = workbench.view
    before = [box.area.y for box in shown_boxes(workbench)]
    most = Wonderwerk.most_panel_scroll(workbench)

    #when
    view.panel_push = 60

    #then
    @test [box.area.y for box in shown_boxes(workbench)] == before .+ 60
    @test Wonderwerk.most_panel_scroll(workbench) == most + 60
    click!(workbench, from_panel(workbench, middle_of(PLAY_BUTTON)))
    @test is_running(workbench)
    close = middle_of(CLOSE_BUTTON) + Point(panel(view).x - (Wonderwerk.USUAL_WIDTH - Wonderwerk.PANEL_WIDTH), 0)
    @test Wonderwerk.is_on_close(workbench, close)
    return nothing
end

inventory_tests = [
    shouldMoveButtonsBelowLongWords,
    shouldShowEachKindOnceWithItsNumber,
    shouldShowHalfBricksApartFromWholeOnes,
    shouldTakeOneOfItsKindAtATime,
    shouldGiveBackThePartThatWasPutAwayLast,
    shouldShowEveryInventoryBoxOneBelowTheOther,
    shouldScrollThePanelDownToTheRestOfTheInventory,
    shouldTakePartFromTheScrolledPanel,
    shouldPressPanelButtonsWhereTheScrollLeftThem,
    shouldNotScrollThePanelWhenItFits,
    shouldPutPartBackWhenDroppedOutsideTheBoard,
    shouldTakePartFromInventoryAndDragIt,
    shouldPutHeldPartBackInInventory,
    shouldRewindWhenPartIsTakenWhileRunning,
    shouldNotMoveFixedParts,
]
