# Movable parts have an outline while arranging; fixed planks have bolts.
# They are drawn on a canvas that raylib zooms, with `(0, 0)` at the bottom left of the board and `y`
# pointing down, so `y` and angles are the other way round than in the world.

start_canvas(view::View) = Raylib.start_shift(Point(0, board(view).height), view.zoom)
end_canvas() = Raylib.end_shift()
to_canvas(view::View, p::Point) = Point(p.x - view.corner.x, view.corner.y - p.y)

function on_canvas(view::View, part::Movable)
    shown = copy(part)
    at = to_canvas(view, middle(part))
    shown.x, shown.y, shown.angle = at.x, at.y, -part.angle
    return shown
end

is_steel(ramp::Ramp) = ramp.material == STEEL
is_steel(::Seesaw) = false

function draw_plank(part::Union{Ramp,Seesaw}, is_fixed::Bool, textures::Textures)
    from, to = ends(part)
    Raylib.line(from, to, THICKNESS, is_steel(part) ? STEEL_EDGE : WOOD_EDGE)
    Raylib.strip(is_steel(part) ? textures.steel : textures.wood, middle(part), part.angle, part.length - 4, THICKNESS)
    if is_fixed
        inset = 12 * direction(part.angle)
        for bolt in (from + inset, to - inset)
            Raylib.disc(bolt, 4.0, STEEL_EDGE)
            Raylib.disc(bolt, 2.0, PAPER)
        end
    end
    return nothing
end

draw(ramp::Ramp, is_fixed::Bool, textures::Textures) = draw_plank(ramp, is_fixed, textures)

function draw(seesaw::Seesaw, is_fixed::Bool, textures::Textures)
    at = middle(seesaw)
    Raylib.line(at, at + Point(-16, 34), 6.0, WOOD_EDGE)
    Raylib.line(at, at + Point(16, 34), 6.0, WOOD_EDGE)
    Raylib.line(at + Point(-22, 34), at + Point(22, 34), 6.0, WOOD_EDGE)
    draw_plank(seesaw, is_fixed, textures)
    Raylib.disc(at, 6.0, DARK)
    return nothing
end

function draw(ball::Ball, ::Bool, ::Textures)
    at = middle(ball)
    Raylib.disc(at, ball.radius, DARK)
    Raylib.disc(at, ball.radius - 2, RED)
    Raylib.line(at, at + (ball.radius - 2) * direction(ball.angle), 3.0, DARK)
    return nothing
end

# The hollow in its face tells a brick from a thick plank.
function draw(brick::Brick, ::Bool, ::Textures)
    from, to = ends(brick)
    along = direction(brick.angle)
    Raylib.line(from, to, BRICK_HEIGHT, BRICK_EDGE)
    Raylib.line(from + 2 * along, to - 2 * along, BRICK_HEIGHT - 4, BRICK_RED)
    Raylib.line(from + 14 * along, to - 14 * along, BRICK_HEIGHT - 24, BRICK_EDGE)
    Raylib.line(from + 16 * along, to - 16 * along, BRICK_HEIGHT - 28, BRICK_RED)
    return nothing
end

# On the screen, where y points down. Filled once it is earned.
function draw_crown(at::Point, size, color::Raylib.Color, is_filled::Bool, width=2.0)
    corners = [Point(x, y) for (x, y) in ((-1, 0.6), (1, 0.6), (1, -0.55), (0.5, 0), (0, -0.75), (-0.5, 0), (-1, -0.55))]
    point(k) = at + size * corners[mod1(k, length(corners))]
    for k in eachindex(corners)
        Raylib.line(point(k), point(k + 1), width, color)
    end
    if is_filled
        Raylib.line(at + size * Point(-1, 0.3), at + size * Point(1, 0.3), 0.6 * size, color)
        foreach(k -> Raylib.line(at + size * Point(0, 0.3), point(k), 0.35 * size, color), 3:7)
    end
    return nothing
end

function draw(basket::Basket, view::View, solved::Bool)
    for (from, to) in sides(basket)
        Raylib.line(to_canvas(view, from), to_canvas(view, to), THICKNESS, solved ? GREEN : STEEL_EDGE)
    end
    return nothing
end

# The floor goes on past the edges of the world, as it does for the balls.
function draw(floor::Floor, view::View)
    depth = -to_canvas(view, Point(0, floor.height)).y
    depth > 0 || return nothing
    middle_height = Point(0, -depth / 2)
    across = Point(board(view).width / view.zoom, 0)
    Raylib.line(middle_height, middle_height + across, depth, DARK)
    return nothing
end

outline(ball::Ball, color::Raylib.Color, width) =
    Raylib.disc(middle(ball), ball.radius + width, color)

function draw(piece::Rubble, view::View)
    at = to_canvas(view, middle(piece))
    half = piece.size / 2 * direction(-piece.angle)
    Raylib.line(at - half, at + half, piece.size, BRICK_EDGE)
    Raylib.line(at - 0.8 * half, at + 0.8 * half, 0.8 * piece.size, BRICK_RED)
    return nothing
end

thickness(::Union{Ramp,Seesaw}) = THICKNESS
thickness(::Brick) = BRICK_HEIGHT

function outline(plank::Union{Ramp,Seesaw,Brick}, color::Raylib.Color, width)
    from, to = ends(plank)
    along = width * direction(plank.angle)
    Raylib.line(from - along, to + along, thickness(plank) + 2 * width, color)
    return nothing
end
