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

# The turned plank is shown faintly while the mouse is on a turn button.
draw_preview(::Ball, ::View, ::PartAction) = nothing
function draw_preview(plank::Union{Ramp,Seesaw}, view::View, action::PartAction)
    action == PUT_BACK && return nothing
    preview = copy(plank)
    preview.angle = turned(plank, action == TURN_CLOCKWISE ? 1 : -1)
    from, to = ends(preview)
    start_canvas(view)
    Raylib.line(to_canvas(view, from), to_canvas(view, to), THICKNESS, GHOST)
    end_canvas()
    return nothing
end

function draw_spots(workbench::Workbench, mouse::Point)
    pointed = workbench.pointed
    pointed === nothing && return nothing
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
            draw_turn_arrow(spot.at, clockwise, clockwise ? BLUE : ORANGE)
        end
    end
    return nothing
end
