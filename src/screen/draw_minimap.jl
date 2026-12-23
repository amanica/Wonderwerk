function draw_map_panel(workbench::Workbench, mouse::Point, parts::Layout=visible_parts(workbench))
    view = workbench.view
    has_zoom = has_control(workbench, ZOOMING)
    has_zoom || minimap_area(view) !== nothing || return nothing
    edge = map_panel(view)
    is_held = workbench.tool == MAP_EDGE || tool_at(workbench, mouse) == MAP_EDGE
    Raylib.box(edge.x, edge.y, edge.width, edge.height, DARK)
    Raylib.box(edge.x + 2, edge.y + 2, edge.width - 4, edge.height - 4, is_held ? SELECTION : PANEL)
    draw_minimap(workbench, parts)
    has_zoom && draw_zoom_buttons(view, mouse)
    return nothing
end

# All planks look alike here, so that the minimap does not give away what is wrong with one.
function draw_minimap(workbench::Workbench, parts::Layout)
    view = workbench.view
    area, frame = minimap_area(view), minimap_frame(view)
    (area === nothing || frame === nothing) && return nothing
    Raylib.box(area.x - 1, area.y - 1, area.width + 2, area.height + 2, DARK)
    Raylib.box(area.x, area.y, area.width, area.height, PAPER)
    place(p) = to_minimap(view, area, p)
    for basket in parts.baskets, (from, to) in sides(basket)
        Raylib.line(place(from), place(to), 2.0, is_solved(workbench) ? GREEN : STEEL_EDGE)
    end
    for ramp in parts.ramps
        from, to = ends(ramp)
        Raylib.line(place(from), place(to), 1.5, WOOD_EDGE)
    end
    for seesaw in parts.seesaws
        from, to = ends(seesaw)
        Raylib.line(place(from), place(to), 1.5, WOOD_EDGE)
    end
    for brick in parts.bricks
        from, to = ends(brick)
        Raylib.line(place(from), place(to), 3.0, BRICK_RED)
    end
    for ball in parts.balls
        Raylib.disc(place(middle(ball)), 2.5, RED)
    end
    corners = (
        Point(frame.x, frame.y),
        Point(frame.x + frame.width, frame.y),
        Point(frame.x + frame.width, frame.y + frame.height),
        Point(frame.x, frame.y + frame.height),
    )
    for k in 1:4
        Raylib.line(corners[k], corners[mod1(k + 1, 4)], 2.0, BLUE)
    end
    return nothing
end
