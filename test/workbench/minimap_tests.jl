# A tall level with something in the inventory, shown whole at first.
function tall_workbench(; width=1120, height=640)
    puzzle = Puzzle(
        "T",
        "G";
        world=Point(1800, 6100),
        fixed=[Floor(6), Ball(900, 6000, 18)],
        movable=["ramp" => Ramp(900, 3000, 0, 600)],
        inventory=["spare" => Ramp(0, 0, 0, 200), "seesaw" => Seesaw(0, 0, 0, 240)],
    )
    workbench = Workbench(puzzle)
    resize!(workbench.view, width, height)
    fit!(workbench.view)
    return workbench
end

function zoomed_workbench(; window...)
    workbench = tall_workbench(; window...)
    zoom!(workbench, 8, middle_of(board(workbench.view)))
    return workbench
end

# Where a place in the world is on the minimap.
function on_minimap(workbench, place)
    area, world = minimap_area(workbench.view), workbench.view.world
    return Point(
        area.x + area.width * place.x / world.x, area.y + area.height * (1 - place.y / world.y)
    )
end
place_in_sight(workbench) = to_world(workbench.view, middle_of(board(workbench.view)))

function shouldShowMinimapOnlyWhenTheLevelDoesNotFit()
    #given
    workbench = tall_workbench()
    @test minimap_area(workbench.view) === nothing

    #when
    zoom!(workbench, 8, middle_of(board(workbench.view)))

    #then
    @test minimap_area(workbench.view) !== nothing

    #when
    fit!(workbench.view)

    #then
    @test minimap_area(workbench.view) === nothing
    return nothing
end

function is_inside(area, outer)
    return outer.x <= area.x && area.x + area.width <= outer.x + outer.width &&
           outer.y <= area.y && bottom_of(area) <= bottom_of(outer)
end

function shouldShowMinimapOnTheBoardWithoutMovingTheInventory()
    for (width, height) in ((1020, 560), (1120, 640), (1890, 1052))
        #given
        workbench = tall_workbench(; width, height)
        inventory_before = [box.area for box in inventory_boxes(workbench)]

        #when
        zoom!(workbench, 8, middle_of(board(workbench.view)))
        area = minimap_area(workbench.view)

        #then
        @test is_inside(area, board(workbench.view))
        @test area.height / area.width ≈ 6100 / 1800
        @test area.height >= 180
        @test [box.area for box in inventory_boxes(workbench)] == inventory_before
    end
    return nothing
end

# Just outside the map, on its border.
border_of(area) = Point(area.x - 4, area.y + area.height / 2)

function drag_border!(workbench, by)
    from = border_of(minimap_area(workbench.view))
    click!(workbench, from)
    explore!(workbench, from + by)
    release!(workbench)
    return nothing
end

function shouldMoveMinimapByItsBorder()
    #given
    workbench = zoomed_workbench()
    before, place = minimap_area(workbench.view), place_in_sight(workbench)
    @test tooltip(workbench, border_of(before)) == "Drag to move the map"

    #when
    drag_border!(workbench, Point(-300, 50))

    #then
    after = minimap_area(workbench.view)
    @test (after.x, after.y) == (before.x - 300, before.y + 50)
    @test (after.width, after.height) == (before.width, before.height)
    @test place_in_sight(workbench) == place
    return nothing
end

function shouldKeepMovedMinimapOnTheBoard()
    #given
    workbench = zoomed_workbench(; width=1890, height=1052)

    #when
    drag_border!(workbench, Point(5000, -5000))

    #then
    @test is_inside(minimap_area(workbench.view), board(workbench.view))

    #when
    resize!(workbench.view, 1020, 560)

    #then
    @test is_inside(minimap_area(workbench.view), board(workbench.view))
    return nothing
end

function shouldNotGrabPartsBehindTheMinimap()
    #given
    workbench = zoomed_workbench()
    area = minimap_area(workbench.view)
    ramp_at = to_screen(workbench.view, Point(900, 3000))

    #when
    drag_border!(workbench, ramp_at - middle_of(area))
    click!(workbench, ramp_at)
    drag!(workbench, Point(500, 3000))
    release!(workbench)

    #then
    @test the_ramp(workbench).x == 900
    @test isempty(action_spots(workbench))
    return nothing
end

function shouldMarkThePartOfTheLevelThatIsInSight()
    #given
    workbench = zoomed_workbench()

    #when
    area, frame = minimap_area(workbench.view), minimap_frame(workbench.view)

    #then
    visible = board(workbench.view).height / workbench.view.zoom
    @test frame.height ≈ area.height * visible / 6100 rtol = 0.05
    @test distance(middle_of(frame), on_minimap(workbench, place_in_sight(workbench))) < 2
    @test area.y <= frame.y && bottom_of(frame) <= bottom_of(area) + 1e-6
    return nothing
end

function shouldGoToThePlaceThatIsClickedOnTheMinimap()
    #given
    workbench = zoomed_workbench()
    zoom = workbench.view.zoom

    #when
    click!(workbench, on_minimap(workbench, Point(900, 4500)))

    #then
    @test abs(place_in_sight(workbench).y - 4500) < 30
    @test workbench.view.zoom == zoom
    return nothing
end

function shouldFollowTheMouseOnTheMinimapUntilItIsReleased()
    #given
    workbench = zoomed_workbench()
    click!(workbench, on_minimap(workbench, Point(900, 4500)))

    #when
    explore!(workbench, on_minimap(workbench, Point(900, 2000)))

    #then
    @test abs(place_in_sight(workbench).y - 2000) < 30

    #when
    release!(workbench)
    explore!(workbench, on_minimap(workbench, Point(900, 4500)))

    #then
    @test abs(place_in_sight(workbench).y - 2000) < 30
    return nothing
end

function shouldStayInsideTheLevelWhenExploringPastTheMinimap()
    #given
    workbench = zoomed_workbench()
    click!(workbench, on_minimap(workbench, Point(900, 4500)))

    #when
    explore!(workbench, Point(0, -5000))

    #then
    @test to_world(workbench.view, Point(0, 0)).y <= 6100 + 1e-6
    return nothing
end

function shouldNotRewindWhenUsingTheMinimap()
    #given
    workbench = zoomed_workbench()
    start!(workbench)
    advance!(workbench, 0.2)

    #when
    click!(workbench, on_minimap(workbench, Point(900, 4500)))

    #then
    @test is_running(workbench)
    return nothing
end

function shouldExplainTheMinimap()
    #given
    workbench = zoomed_workbench()
    at = on_minimap(workbench, Point(900, 4500))

    #then
    @test tooltip(workbench, at) == "Click or drag to look there"

    #when
    fit!(workbench.view)

    #then
    @test tooltip(workbench, at) == ""
    return nothing
end

function shouldKeepMinimapOffTheScrollBars()
    #given
    workbench = zoomed_workbench()
    zoom!(workbench, 4, middle_of(board(workbench.view)))
    up, across = up_bar(workbench.view), across_bar(workbench.view)

    #when
    drag_border!(workbench, Point(5000, 5000))

    #then
    area, border = minimap_area(workbench.view), 8
    @test area.x + area.width + border <= up.x
    @test bottom_of(area) + border <= across.y
    return nothing
end

# Baskets are usually low on the right, and the sky above them is empty.
function shouldRestInTheTopRightCornerOfTheBoard()
    #given
    workbench = zoomed_workbench()

    #when
    panel, shown = map_panel(workbench.view), board(workbench.view)

    #then
    @test panel.y < shown.y + shown.height / 4
    @test panel.x + panel.width > shown.x + 3shown.width / 4
    return nothing
end

minimap_tests = [
    shouldRestInTheTopRightCornerOfTheBoard,
    shouldKeepMinimapOffTheScrollBars,
    shouldShowMinimapOnlyWhenTheLevelDoesNotFit,
    shouldShowMinimapOnTheBoardWithoutMovingTheInventory,
    shouldMoveMinimapByItsBorder,
    shouldKeepMovedMinimapOnTheBoard,
    shouldNotGrabPartsBehindTheMinimap,
    shouldMarkThePartOfTheLevelThatIsInSight,
    shouldGoToThePlaceThatIsClickedOnTheMinimap,
    shouldFollowTheMouseOnTheMinimapUntilItIsReleased,
    shouldStayInsideTheLevelWhenExploringPastTheMinimap,
    shouldNotRewindWhenUsingTheMinimap,
    shouldExplainTheMinimap,
]
