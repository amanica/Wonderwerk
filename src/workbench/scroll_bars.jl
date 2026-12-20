# Thin bars on the board that show which part of a large world is in sight, and can be dragged.

const BAR_THICKNESS = 6.0

"The bar at the right of the board, or nothing when the world is not too high."
function up_bar(view::View)
    can_scroll_up(view) || return nothing
    free = room(view).y
    length = free^2 / (view.zoom * view.world.y)
    top = free - (view.corner.y - lowest(view)) / view.world.y * free - length
    return Area(board(view).width - 9, top, BAR_THICKNESS, length)
end

"The bar at the bottom of the board, or nothing when the world is not too wide."
function across_bar(view::View)
    can_scroll_across(view) || return nothing
    free = room(view).x
    left = view.corner.x / view.world.x * free
    return Area(left, board(view).height - 9, free^2 / (view.zoom * view.world.x), BAR_THICKNESS)
end

bar_tool_at(view::View, at::Point) =
    if !contains(board(view), at)
        NO_TOOL
    elseif can_scroll_up(view) && at.x >= room(view).x
        UP_BAR
    elseif can_scroll_across(view) && at.y >= room(view).y
        ACROSS_BAR
    else
        NO_TOOL
    end

# Scroll until the top or the left end of the bar is at this place on the screen.
function put_up_bar!(view::View, top::Real)
    bar = up_bar(view)
    bar === nothing || scroll!(view, Point(0, (bar.y - top) / room(view).y * view.world.y))
    return nothing
end
function put_across_bar!(view::View, left::Real)
    bar = across_bar(view)
    bar === nothing || scroll!(view, Point((left - bar.x) / room(view).x * view.world.x, 0))
    return nothing
end

# Next to the bar, its middle goes to the mouse.
grip_on(start, length, at) = start <= at <= start + length ? start - at : -length / 2
