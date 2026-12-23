# How far the view moved on the screen: right and up.
moved_on_screen(view, from) = view.zoom * (view.corner - from)
notch(view) = 1 / view.zoom * Point(0, 60)

function shouldGlideWhenTheWheelTurns()
    #given
    workbench = zoomed_workbench()
    view = workbench.view
    from, heights = view.corner, Float64[]

    #when
    scroll_smoothly!(workbench, notch(view))
    watch!(() -> push!(heights, moved_on_screen(view, from).y), workbench, 0.6)

    #then
    @test 0 < first(heights) < 20
    @test maximum(diff(heights)) < 20
    @test issorted(heights)
    @test last(heights) ≈ 60 atol = 1
    return nothing
end

function shouldAddUpQuickTurnsOfTheWheel()
    #given
    workbench = zoomed_workbench()
    view = workbench.view
    from = view.corner

    #when
    for _ in 1:3
        scroll_smoothly!(workbench, notch(view))
        watch!(workbench, 0.05)
    end
    watch!(workbench, 0.6)

    #then
    @test moved_on_screen(view, from).y ≈ 180 atol = 2
    return nothing
end

# Otherwise turning back would first have to undo what went past the edge.
function shouldTurnBackAtOnceAtTheEdge()
    #given
    workbench = zoomed_workbench()
    view = workbench.view
    scroll!(workbench, Point(0, 99999))
    scroll_smoothly!(workbench, 50 * notch(view))
    watch!(workbench, 0.1)
    from = view.corner

    #when
    scroll_smoothly!(workbench, -1 * notch(view))
    watch!(workbench, 0.6)

    #then
    @test moved_on_screen(view, from).y ≈ -60 atol = 1
    return nothing
end

function shouldStopGlidingWhenScrollBarIsDragged()
    #given
    workbench = zoomed_workbench()
    scroll_smoothly!(workbench, 5 * notch(workbench.view))
    watch!(workbench, 0.05)

    #when
    drag_bar!(workbench, up_bar, Point(0, 10))
    from = workbench.view.corner
    watch!(workbench, 0.6)

    #then
    @test workbench.view.corner == from
    return nothing
end

function shouldGlideByHandInsteadOfFollowing()
    #given
    workbench = zoomed_in(tall_puzzle())
    start!(workbench)
    watch!(workbench, 3)

    #when
    scroll_smoothly!(workbench, -1 * notch(workbench.view))
    watch!(workbench, 0.44)
    from = workbench.view.corner
    watch!(workbench, 0.04)

    #then
    @test distance(workbench.view.corner, from) < 1
    return nothing
end

smooth_scrolling_tests = [
    shouldGlideWhenTheWheelTurns,
    shouldAddUpQuickTurnsOfTheWheel,
    shouldTurnBackAtOnceAtTheEdge,
    shouldStopGlidingWhenScrollBarIsDragged,
    shouldGlideByHandInsteadOfFollowing,
]
