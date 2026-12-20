function draw_turn_arrow(at::Point, clockwise::Bool, color::Raylib.Color)
    mirror = clockwise ? 1 : -1
    rim(angle) = at + Point(9 * mirror * cos(angle), 9 * sin(angle))
    first_angle, last_angle = deg2rad(150), deg2rad(400)
    for k in 0:11
        angle = first_angle + k / 12 * (last_angle - first_angle)
        Raylib.line(rim(angle), rim(angle + (last_angle - first_angle) / 12), 3.0, color)
    end
    along = Point(-mirror * sin(last_angle), cos(last_angle))
    across = Point(-along.y, along.x)
    tip = rim(last_angle) + 4 * along
    Raylib.line(tip, tip - 8 * along + 6 * across, 3.0, color)
    Raylib.line(tip, tip - 8 * along - 6 * across, 3.0, color)
    return nothing
end

function draw_put_back(at::Point, color::Raylib.Color)
    Raylib.line(at + Point(0, -10), at + Point(0, 2), 3.0, color)
    Raylib.line(at + Point(0, 4), at + Point(-5, -2), 3.0, color)
    Raylib.line(at + Point(0, 4), at + Point(5, -2), 3.0, color)
    Raylib.line(at + Point(-9, 2), at + Point(-9, 9), 3.0, color)
    Raylib.line(at + Point(9, 2), at + Point(9, 9), 3.0, color)
    Raylib.line(at + Point(-10, 9), at + Point(10, 9), 3.0, color)
    return nothing
end

# The turned part is shown faintly while the mouse is on a turn button.
draw_preview(::Ball, ::View, ::PartAction) = nothing
function draw_preview(plank::Union{Ramp,Seesaw,Brick}, view::View, action::PartAction)
    action == PUT_BACK && return nothing
    preview = copy(plank)
    preview.angle = turned(plank, action == TURN_CLOCKWISE ? 1 : -1)
    from, to = ends(preview)
    start_canvas(view)
    Raylib.line(to_canvas(view, from), to_canvas(view, to), thickness(plank), GHOST)
    end_canvas()
    return nothing
end

# An arrow with two heads along the plank.
function draw_handle(at::Point, plank::Movable, is_chosen::Bool)
    Raylib.disc(at, HANDLE_RADIUS, DARK)
    Raylib.disc(at, HANDLE_RADIUS - 2, is_chosen ? MOVABLE : CARD)
    arrow = is_chosen ? CARD : DARK
    along = direction(-plank.angle)
    across = Point(-along.y, along.x)
    for side in (-1, 1)
        tip = at + 6 * side * along
        Raylib.line(at, tip, 2.0, arrow)
        Raylib.line(tip, tip - 4 * side * along + 3 * across, 2.0, arrow)
        Raylib.line(tip, tip - 4 * side * along - 3 * across, 2.0, arrow)
    end
    return nothing
end

function draw_spots(workbench::Workbench, mouse::Point)
    pointed = workbench.pointed
    pointed === nothing && return nothing
    stretch = workbench.stretch
    under_mouse = handle_at(workbench, mouse)
    for (index, at) in enumerate(end_handles(workbench))
        is_chosen = stretch === nothing ? index == under_mouse : stretch.is_right == (index == 2)
        draw_handle(at, pointed.part, is_chosen)
    end
    stretch === nothing || return nothing
    chosen = spot_at(workbench, mouse)
    chosen === nothing || draw_preview(pointed.part, workbench.view, chosen.action)
    for spot in action_spots(workbench)
        is_chosen = chosen !== nothing && chosen.action == spot.action
        Raylib.disc(spot.at, SPOT_RADIUS, DARK)
        Raylib.disc(spot.at, SPOT_RADIUS - 2, is_chosen ? GLOW : CARD)
        if spot.action == PUT_BACK
            draw_put_back(spot.at, DARK)
        else
            clockwise = spot.action == TURN_CLOCKWISE
            blocked = is_turn_blocked(workbench, pointed, clockwise ? 1 : -1)
            draw_turn_arrow(spot.at, clockwise, blocked ? RED : MOVABLE)
        end
    end
    return nothing
end
