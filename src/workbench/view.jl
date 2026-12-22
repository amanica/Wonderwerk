const USUAL_WIDTH = 1120
const USUAL_HEIGHT = 640
const PANEL_WIDTH = 220
const HINT_HEIGHT = 40

"""
    View(world, width, height)

Which part of a world is shown in a window of `width` by `height`. The board shows the world; the
panel is to its right and the hints are below it. Screen positions start at the top left.
"""
mutable struct View
    world::Point
    width::Float64
    height::Float64
    # The position in the world that is at the bottom left of the board.
    corner::Point
    # Pixels on the screen for each unit of the world.
    zoom::Float64
    # Whether the world keeps filling the board when the window changes.
    is_fitted::Bool
    # Where the player put the top left of the minimap on the screen.
    map_corner::Union{Nothing,Point}
    # How far the panel is scrolled down, as the player asked; less while there is less to see.
    panel_scroll::Float64
    # How far the words at the top of the panel push everything below them down.
    panel_push::Float64
end

function View(world::Point, width::Real, height::Real)
    view = View(world, width, height, Point(0, 0), 1, false, nothing, 0.0, 0.0)
    scroll!(view, Point(0, lowest(view)))
    return view
end

board(view::View) = Area(0, 0, view.width - PANEL_WIDTH, view.height - HINT_HEIGHT)
panel(view::View) = Area(view.width - PANEL_WIDTH, 0, PANEL_WIDTH, view.height)

to_screen(view::View, p::Point) =
    Point((p.x - view.corner.x) * view.zoom, board(view).height - (p.y - view.corner.y) * view.zoom)
to_world(view::View, p::Point) =
    Point(p.x / view.zoom + view.corner.x, (board(view).height - p.y) / view.zoom + view.corner.y)

"The same place in the panel of a window of the usual size."
to_panel(view::View, p::Point) = p - Point(panel(view).x - (USUAL_WIDTH - PANEL_WIDTH), 0)

# The room that is kept free for a scroll bar, so that it never hides the edge of the world.
const SCROLL_BAR_SPACE = 12

# Keeps rounding from showing a bar when the world fits exactly.
const FITS = 1e-6

# Room for one scroll bar can be what makes the other one necessary.
function can_scroll_up(view::View)
    free = view.zoom * view.world.x > board(view).width + FITS ? SCROLL_BAR_SPACE : 0
    return view.zoom * view.world.y > board(view).height - free + FITS
end
can_scroll_across(view::View) =
    view.zoom * view.world.x >
    board(view).width - (can_scroll_up(view) ? SCROLL_BAR_SPACE : 0) + FITS

"The width and height of the board without the scroll bars."
room(view::View) = Point(
    board(view).width - (can_scroll_up(view) ? SCROLL_BAR_SPACE : 0),
    board(view).height - (can_scroll_across(view) ? SCROLL_BAR_SPACE : 0),
)

# The height in the world at the bottom of the board when scrolled all the way down.
lowest(view::View) = (room(view).y - board(view).height) / view.zoom

# The corner closest to `to` that shows no more than the world.
function corner_within_world(view::View, to::Point)
    spare = view.world - 1 / view.zoom * room(view)
    bottom = lowest(view)
    # A world that fits stands in the middle, at the bottom, but never behind a scroll bar.
    centered = (view.world.x - board(view).width / view.zoom) / 2
    x = can_scroll_across(view) ? clamp(to.x, 0, spare.x) : max(centered, spare.x)
    y = can_scroll_up(view) ? clamp(to.y, bottom, bottom + spare.y) : bottom
    return Point(x, y)
end

"    scroll!(view, by)\n\nShow what is further right and up by `by`, up to the edge of the world."
function scroll!(view::View, by::Point)
    view.corner = corner_within_world(view, view.corner + by)
    return nothing
end

const MOST_ZOOM = 3.0

# Far enough to see the whole world, but a world that fits is not made smaller.
fitting_zoom(view::View) =
    min(board(view).width / view.world.x, board(view).height / view.world.y)
least_zoom(view::View) = min(1, fitting_zoom(view))
most_zoom(view::View) = max(MOST_ZOOM, fitting_zoom(view))

"    fit!(view)\n\nShow the whole world as large as possible, also when the window changes later."
function fit!(view::View)
    view.zoom = fitting_zoom(view)
    view.is_fitted = true
    scroll!(view, Point(0, lowest(view) - view.corner.y))
    return nothing
end

"    zoom!(view, factor, at)\n\nMake everything `factor` times as large, around the place `at` on the screen."
function zoom!(view::View, factor::Real, at::Point)
    factor == 1 && return nothing
    place = to_world(view, at)
    view.is_fitted = false
    view.zoom = clamp(view.zoom * factor, least_zoom(view), most_zoom(view))
    scroll!(view, place - to_world(view, at))
    return nothing
end

"    wheel_zoom(wheel)\n\nHow much larger a turn of the mouse wheel makes everything."
wheel_zoom(wheel::Point) = 1.2^wheel.y

const WHEEL_SCROLL = 60.0

"    wheel_scroll(view, wheel, sideways)\n\nHow far a turn of the mouse wheel scrolls. Sideways also when the world has nothing above."
wheel_scroll(view::View, wheel::Point, sideways::Bool) =
    if sideways || !can_scroll_up(view)
        Point(-WHEEL_SCROLL * (wheel.x + wheel.y), 0)
    else
        WHEEL_SCROLL * Point(-wheel.x, wheel.y)
    end

function Base.resize!(view::View, width::Real, height::Real)
    was_lowest = view.corner.y <= lowest(view)
    view.width, view.height = width, height
    view.is_fitted && return fit!(view)
    view.zoom = max(view.zoom, least_zoom(view))
    # Stay at the floor if it was in sight.
    scroll!(view, Point(0, was_lowest ? lowest(view) - view.corner.y : 0))
    return nothing
end

# In the order in which their buttons stand.
@enum ZoomAction ZOOM_OUT SHOW_ALL ZOOM_IN

"Where a zoom button is on the screen: in a row at the bottom of the map panel."
function zoom_button(view::View, action::ZoomAction)
    area = map_panel(view)
    left = area.x + round((area.width - ZOOM_ROW.x) / 2)
    top = area.y + area.height - MAP_BORDER - ZOOM_ROW.y
    return Area(left + (ZOOM_BUTTON.x + ZOOM_SPACE) * Int(action), top, ZOOM_BUTTON.x, ZOOM_BUTTON.y)
end

function zoom_action_at(view::View, at::Point)
    for action in (ZOOM_OUT, SHOW_ALL, ZOOM_IN)
        contains(zoom_button(view, action), at) && return action
    end
    return nothing
end
