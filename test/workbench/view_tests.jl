# A view shows a part of the world in a window. Screen positions start at the top left.

const WORLD = Point(2000, 1200)

# The room that is kept free for a scroll bar.
const BAR = 12

function shouldShowBottomLeftOfTheWorldFirst()
    #given
    view = View(WORLD, 1120, 640)

    #when
    corner = to_screen(view, Point(0, 0))

    #then
    @test corner == Point(0, board(view).height - BAR)
    return nothing
end

function shouldShowHigherPointsHigherOnTheScreen()
    #given
    view = View(WORLD, 1120, 640)

    #when
    low, high = to_screen(view, Point(100, 50)), to_screen(view, Point(100, 250))

    #then
    @test low.y - high.y == 200
    return nothing
end

function shouldFindWorldPositionUnderTheMouseAfterScrolling()
    #given
    view = View(WORLD, 1120, 640)
    mouse = Point(300, 200)
    before = to_world(view, mouse)

    #when
    scroll!(view, Point(150, 80))

    #then
    @test to_world(view, mouse) == before + Point(150, 80)
    @test to_screen(view, to_world(view, mouse)) == mouse
    return nothing
end

function shouldNotScrollPastTheEdgeOfTheWorld()
    #given
    view = View(WORLD, 1120, 640)
    area = board(view)

    #when
    scroll!(view, Point(9999, 9999))

    #then
    @test to_screen(view, WORLD) == Point(area.width - BAR, 0)

    #when
    scroll!(view, Point(-9999, -9999))

    #then
    @test to_screen(view, Point(0, 0)) == Point(0, area.height - BAR)
    return nothing
end

function shouldNotScrollWorldThatFits()
    #given
    view = View(Point(400, 300), 1120, 640)
    before = to_screen(view, Point(0, 0))

    #when
    scroll!(view, Point(50, 50))

    #then
    @test to_screen(view, Point(0, 0)) == before
    return nothing
end

function shouldShowMoreOfTheWorldInLargerWindow()
    #given
    view = View(WORLD, 1120, 640)
    before = board(view)

    #when
    resize!(view, 1420, 840)

    #then
    @test board(view).width == before.width + 300
    @test board(view).height == before.height + 200
    @test panel(view).x == board(view).width
    @test panel(view).width == 220
    return nothing
end

function shouldKeepFloorOfWideWorldAboveTheScrollBar()
    #given
    view = View(Point(2000, 400), 1120, 640)

    #when
    corner = to_screen(view, Point(0, 0))

    #then
    @test corner == Point(0, board(view).height - BAR)
    return nothing
end

function shouldScrollUpAndDownWithTheWheel()
    #given
    view = View(WORLD, 1120, 640)

    #when
    by = wheel_scroll(view, Point(0, 1), false)

    #then
    @test by.x == 0
    @test by.y > 0
    return nothing
end

function shouldScrollSidewaysWithShiftAndTheWheel()
    #given
    view = View(WORLD, 1120, 640)

    #when
    by = wheel_scroll(view, Point(0, -1), true)

    #then
    @test by.x > 0
    @test by.y == 0
    return nothing
end

function shouldKeepFloorInSightWhenWindowShrinks()
    #given
    view = View(Point(900, 600), 1120, 640)

    #when
    resize!(view, 1020, 560)

    #then
    @test to_screen(view, Point(0, 0)) == Point(0, board(view).height - BAR)
    return nothing
end

function shouldZoomInAroundTheMouse()
    #given
    view = View(WORLD, 1120, 640)
    scroll!(view, Point(400, 300))
    mouse = Point(300, 200)
    before = to_world(view, mouse)

    #when
    zoom!(view, 2, mouse)

    #then
    @test distance(to_world(view, mouse), before) < 1e-6
    @test distance(to_screen(view, before + Point(50, 0)), mouse + Point(100, 0)) < 1e-6
    return nothing
end

function shouldZoomOutUntilTheWholeWorldIsVisible()
    #given
    view = View(WORLD, 1120, 640)

    #when
    zoom!(view, 0.001, Point(300, 200))

    #then
    bottom_left, top_right = to_screen(view, Point(0, 0)), to_screen(view, WORLD)
    @test bottom_left.x >= 0 && bottom_left.y <= board(view).height
    @test top_right.x <= board(view).width && top_right.y >= 0
    @test top_right.x - bottom_left.x > board(view).width / 2
    return nothing
end

function shouldNotZoomInWithoutLimit()
    #given
    view = View(WORLD, 1120, 640)

    #when
    zoom!(view, 1000, Point(300, 200))

    #then
    shown = to_screen(view, Point(100, 0)).x - to_screen(view, Point(0, 0)).x
    @test shown ≈ 300
    return nothing
end

function shouldKeepEdgeOfTheWorldClearOfTheBarsWhenZoomedIn()
    #given
    view = View(Point(900, 600), 1120, 640)
    zoom!(view, 2, Point(300, 200))

    #when
    scroll!(view, Point(9999, -9999))

    #then
    corner = to_screen(view, Point(900, 0))
    @test distance(corner, Point(board(view).width - BAR, board(view).height - BAR)) < 1e-6
    return nothing
end

function shouldZoomInWhenWheelTurnsUp()
    #when
    closer, further = wheel_zoom(Point(0, 1)), wheel_zoom(Point(0, -1))

    #then
    @test closer > 1
    @test closer * further ≈ 1
    @test wheel_zoom(Point(0, 0)) == 1
    return nothing
end

# How much of the board the world takes up, across and up. The fullest of the two is 1 if it fits.
function filled(view)
    low, high = to_screen(view, Point(0, 0)), to_screen(view, view.world)
    return ((high.x - low.x) / board(view).width, (low.y - high.y) / board(view).height)
end

function shouldFillTheBoardWithSmallWorld()
    #given
    view = View(Point(900, 600), 1890, 1052)

    #when
    fit!(view)

    #then
    @test maximum(filled(view)) ≈ 1
    return nothing
end

function shouldShowAllOfLargeWorldWhenFitted()
    #given
    view = View(WORLD, 1120, 640)

    #when
    fit!(view)

    #then
    @test maximum(filled(view)) ≈ 1
    return nothing
end

function shouldKeepFillingTheBoardWhenWindowChanges()
    #given
    view = View(Point(900, 600), 1120, 640)
    fit!(view)

    #when
    resize!(view, 1890, 1052)

    #then
    @test maximum(filled(view)) ≈ 1

    #when
    resize!(view, 1020, 560)

    #then
    @test maximum(filled(view)) ≈ 1
    return nothing
end

function shouldKeepZoomOfThePlayerWhenWindowChanges()
    #given
    view = View(Point(900, 600), 1120, 640)
    fit!(view)
    zoom!(view, 2, Point(300, 200))
    width() = to_screen(view, Point(100, 0)).x - to_screen(view, Point(0, 0)).x
    before = width()

    #when
    resize!(view, 1400, 800)

    #then
    @test width() ≈ before
    return nothing
end

view_tests = [
    shouldFillTheBoardWithSmallWorld,
    shouldShowAllOfLargeWorldWhenFitted,
    shouldKeepFillingTheBoardWhenWindowChanges,
    shouldKeepZoomOfThePlayerWhenWindowChanges,
    shouldZoomInAroundTheMouse,
    shouldZoomOutUntilTheWholeWorldIsVisible,
    shouldNotZoomInWithoutLimit,
    shouldKeepEdgeOfTheWorldClearOfTheBarsWhenZoomedIn,
    shouldZoomInWhenWheelTurnsUp,
    shouldKeepFloorInSightWhenWindowShrinks,
    shouldKeepFloorOfWideWorldAboveTheScrollBar,
    shouldScrollUpAndDownWithTheWheel,
    shouldScrollSidewaysWithShiftAndTheWheel,
    shouldShowBottomLeftOfTheWorldFirst,
    shouldShowHigherPointsHigherOnTheScreen,
    shouldFindWorldPositionUnderTheMouseAfterScrolling,
    shouldNotScrollPastTheEdgeOfTheWorld,
    shouldNotScrollWorldThatFits,
    shouldShowMoreOfTheWorldInLargerWindow,
]
