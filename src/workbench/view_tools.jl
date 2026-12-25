# The map panel and the scroll bars lie on top of the board and move the view. So does dragging empty space.

"The part of the minimap or the scroll bar that is at `at` on the screen."
function tool_at(workbench::Workbench, at::Point)
    has_map_panel = minimap_area(workbench.view) !== nothing || has_control(workbench, ZOOMING)
    tool = has_map_panel ? map_tool_at(workbench.view, at) : NO_TOOL
    return tool == NO_TOOL ? bar_tool_at(workbench.view, at) : tool
end

function tool_grip(view::View, tool::ViewTool, at::Point)
    area = map_panel(view)
    tool == MAP_EDGE && return Point(area.x, area.y) - at
    bar = up_bar(view)
    tool == UP_BAR && bar !== nothing && return Point(0, grip_on(bar.y, bar.height, at.y))
    bar = across_bar(view)
    tool == ACROSS_BAR && bar !== nothing && return Point(grip_on(bar.x, bar.width, at.x), 0)
    return Point(0, 0)
end

# The mouse went down on a tool.
function grab_tool!(workbench::Workbench, at::Point)
    workbench.tool = tool_at(workbench, at)
    workbench.tool_grip = tool_grip(workbench.view, workbench.tool, at)
    explore!(workbench, at)
    return nothing
end

function press_empty_space!(workbench::Workbench, at::Point)
    workbench.tool = EMPTY_SPACE
    workbench.press = at
    # The place in the world to keep under the mouse.
    workbench.tool_grip = to_world(workbench.view, at)
    return nothing
end

"""
    explore!(workbench, at)

With the mouse at `at`, use the tool it went down on: look at a place on the minimap, move the map by
its border, drag a scroll bar, a zoom button or the empty space, or change the speed. Does nothing without one.
"""
function explore!(workbench::Workbench, at::Point)
    view, tool = workbench.view, workbench.tool
    tool == NO_TOOL && return nothing
    tool == SLIDER && return slide_speed!(workbench, at)
    tool == ZOOM_DRAG && return drag_zoom!(workbench, at)
    place = at + workbench.tool_grip
    if tool == MAP_EDGE
        view.map_corner = place
        return nothing
    end
    tool == EMPTY_SPACE && is_tap!(workbench, at) && return nothing
    tool == MAP || (workbench.quiet = 0.0)
    workbench.to_scroll = Point(0, 0)
    if tool == MAP
        look_at_map!(view, at)
    elseif tool == EMPTY_SPACE
        scroll!(view, workbench.tool_grip - to_world(view, at))
    elseif tool == UP_BAR
        put_up_bar!(view, place.y)
    else
        put_across_bar!(view, place.x)
    end
    return nothing
end
