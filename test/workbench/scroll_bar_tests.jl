# Zoomed in so far that both bars show. The bars are the parts that can be dragged.
function workbench_with_bars()
    workbench = zoomed_workbench()
    zoom!(workbench, 4, middle_of(board(workbench.view)))
    return workbench
end

function drag_bar!(workbench, bar, by)
    from = middle_of(bar(workbench.view))
    click!(workbench, from)
    explore!(workbench, from + by)
    release!(workbench)
    return nothing
end

function shouldHaveNoScrollBarsWhenTheLevelFits()
    #given
    view = tall_workbench().view

    #then
    @test up_bar(view) === nothing
    @test across_bar(view) === nothing
    return nothing
end

function shouldMoveBarsAlongWithTheMouse()
    for (bar, by) in ((up_bar, Point(0, -60)), (across_bar, Point(40, 0)))
        #given
        workbench = workbench_with_bars()
        before, place = bar(workbench.view), place_in_sight(workbench)

        #when
        drag_bar!(workbench, bar, by)

        #then
        after = bar(workbench.view)
        @test after.x ≈ before.x + by.x
        @test after.y ≈ before.y + by.y
        # Up on the screen is up in the world, and right is right.
        moved = place_in_sight(workbench) - place
        @test sign(moved.x) == sign(by.x)
        @test sign(moved.y) == -sign(by.y)
    end
    return nothing
end

function shouldStopBarsAtTheEnds()
    #given
    workbench = workbench_with_bars()

    #when
    drag_bar!(workbench, up_bar, Point(0, -5000))

    #then
    @test up_bar(workbench.view).y ≈ 0 atol = 1e-6
    @test to_world(workbench.view, Point(0, 0)).y ≈ 6100
    return nothing
end

function shouldGoToThePlaceThatIsClickedNextToTheBar()
    #given
    workbench = workbench_with_bars()
    bar = up_bar(workbench.view)
    at = Point(middle_of(bar).x, bar.y - 80)

    #when
    click!(workbench, at)
    release!(workbench)

    #then
    @test middle_of(up_bar(workbench.view)).y ≈ at.y
    return nothing
end

function shouldStopFollowingButNotRewindWhenBarIsDragged()
    #given
    workbench = zoomed_in(tall_puzzle())
    start!(workbench)
    watch!(workbench, 3)

    #when
    drag_bar!(workbench, up_bar, Point(0, 100))
    corner = workbench.view.corner
    watch!(workbench, 0.5)

    #then
    @test is_running(workbench)
    @test workbench.view.corner == corner
    return nothing
end

scroll_bar_tests = [
    shouldHaveNoScrollBarsWhenTheLevelFits,
    shouldMoveBarsAlongWithTheMouse,
    shouldStopBarsAtTheEnds,
    shouldGoToThePlaceThatIsClickedNextToTheBar,
    shouldStopFollowingButNotRewindWhenBarIsDragged,
]
