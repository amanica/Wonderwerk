# While parts are arranged, a mouse that rests near the edge of the board slowly scrolls the view that way.

# How near the edge, in pixels on the screen, and how still the mouse has to be meanwhile.
const EDGE_ZONE = 40.0
const EDGE_STILL = 8.0
# The seconds it rests before the view moves, and those in which it picks up speed.
const EDGE_WAIT = 0.4
const EDGE_PICKING_UP = 0.6
# Pixels on the screen a second, at full speed.
const EDGE_SPEED = 360.0

# Which way the edges near `at` lie, as -1, 0 or 1 across and up the level.
function edge_way(view::View, at::Point)
    shown = board(view)
    contains(shown, at) || return Point(0, 0)
    across = at.x < shown.x + EDGE_ZONE ? -1 : at.x > shown.x + shown.width - EDGE_ZONE ? 1 : 0
    up = at.y < shown.y + EDGE_ZONE ? 1 : at.y > shown.y + shown.height - EDGE_ZONE ? -1 : 0
    return Point(across, up)
end

"""
    scroll_at_edge!(workbench, at, seconds)

Scroll towards the edges of the board that the mouse at `at` is near, once it has rested there. Not while the
machine runs, as the view then goes along with a ball, nor while a scroll bar or the minimap is held.
"""
function scroll_at_edge!(workbench::Workbench, at::Point, seconds::Real)
    view = workbench.view
    way = edge_way(view, at)
    is_on_tool = workbench.tool != NO_TOOL || contains(map_panel(view), at)
    if workbench.machine !== nothing || is_on_tool || way == Point(0, 0)
        workbench.edge_rest = nothing
        return nothing
    end
    rest = workbench.edge_rest
    if rest === nothing || distance(rest, at) > EDGE_STILL
        workbench.edge_rest, workbench.edge_seconds = at, 0.0
        return nothing
    end
    workbench.edge_seconds += seconds
    waited = workbench.edge_seconds - EDGE_WAIT
    waited > 0 || return nothing
    speed = EDGE_SPEED * min(1.0, waited / EDGE_PICKING_UP) / view.zoom
    scroll!(workbench, speed * seconds * way)
    return nothing
end
