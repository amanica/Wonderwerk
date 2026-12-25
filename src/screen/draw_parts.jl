# Movable parts have an outline while arranging; fixed planks have bolts.
# They are drawn on a canvas that raylib zooms, with `(0, 0)` at the bottom left of the board and `y`
# pointing down, so `y` and angles are the other way round than in the world.

# `at` is where the top left of the board is on the screen.
start_canvas(view::View, at::Point=Point(0, 0)) = Raylib.start_shift(at + Point(0, board(view).height), view.zoom)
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

# Raylib draws only the side of a triangle that faces it, so both are drawn.
function filled_triangle(corners::Vector{Point}, color::Raylib.Color)
    a, b, c = corners
    Raylib.triangle(a, b, c, color)
    Raylib.triangle(a, c, b, color)
    return nothing
end

"    grown(corners, by)\n\nThe triangle `corners` with every side moved `by` outward, or inward when negative."
function grown(corners::Vector{Point}, by::Real)
    a, b, c = corners
    sides = (distance(b, c), distance(c, a), distance(a, b))
    inner = 1 / sum(sides) * (sides[1] * a + sides[2] * b + sides[3] * c)
    u, v = b - a, c - a
    # Twice the area over the length all round.
    radius = abs(u.x * v.y - u.y * v.x) / sum(sides)
    scale = (radius + by) / radius
    return [inner + scale * (corner - inner) for corner in corners]
end

# Lying on the screen, where y points down.
canvas_corners(brick::Brick) = brick_corners(brick, -1)

function draw_wedge(brick::Brick)
    corners = canvas_corners(brick)
    filled_triangle(corners, BRICK_EDGE)
    filled_triangle(grown(corners, -2), BRICK_RED)
    return nothing
end

# The hollow in its face tells a brick from a thick plank.
function draw(brick::Brick, ::Bool, ::Textures)
    brick.is_wedge && return draw_wedge(brick)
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

function draw(basket::Basket, view::View, solved::Bool; flag=flag_scale(view))
    rise = basket.height + 36 * flag
    draw_flag(to_canvas(view, Point(basket.x, basket.y)), -rise, solved, flag)
    for (from, to) in sides(basket)
        Raylib.line(to_canvas(view, from), to_canvas(view, to), THICKNESS, solved ? GREEN : STEEL_EDGE)
    end
    return nothing
end

# Zoomed far out the flag stays big enough on the screen to find the goal by.
flag_scale(view::View) = max(1.0, 0.7 / view.zoom)

# Marks where the puzzle is won: a pole of `length` (negative is up) with a pennant at its end.
function draw_flag(foot::Point, length::Real, solved::Bool, scale::Real)
    tip = foot + Point(0, length)
    Raylib.line(foot, tip, 3.0 * scale, DARK)
    back = tip - Point(0, sign(length) * 18 * scale)
    point = 0.5 * (tip + back) + Point(26 * scale, 0)
    top, bottom = tip.y < back.y ? (tip, back) : (back, tip)
    Raylib.triangle(top, bottom, point, solved ? GREEN : RED)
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

function draw_shadow(part::Union{Ramp,Seesaw,Brick}, offset::Point)
    part isa Brick && part.is_wedge && return filled_triangle([c + offset for c in canvas_corners(part)], SHADOW)
    from, to = ends(part)
    Raylib.line(from + offset, to + offset, thickness(part), SHADOW)
    return nothing
end

draw_shadow(ball::Ball, offset::Point) = Raylib.disc(middle(ball) + offset, ball.radius, SHADOW)

function draw_shadow(balloon::Balloon, view::View, offset::Point)
    at, r = to_canvas(view, middle(balloon)), balloon.radius
    Raylib.disc(at + offset + Point(0, 0.1r), 0.9r, SHADOW)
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
    plank isa Brick && plank.is_wedge && return filled_triangle(grown(canvas_corners(plank), width), color)
    from, to = ends(plank)
    along = width * direction(plank.angle)
    Raylib.line(from - along, to + along, thickness(plank) + 2 * width, color)
    return nothing
end

# A string hangs below it, which shows which way is up.
function draw(balloon::Balloon, view::View)
    at, r = to_canvas(view, middle(balloon)), balloon.radius
    Raylib.line(at + Point(0, r), at + Point(-4, 2.2 * r), 1.5, DARK)
    Raylib.line(at + Point(-3, r + 2), at + Point(3, r + 2), 4.0, DARK)
    # Round at the top and narrowing to the knot, out of discs: first the edge, then the skin.
    body = [(at + Point(0, r * (0.75t - 0.15)), r * (0.92 - 0.6t^1.5)) for t in 0:0.1:1]
    foreach(((c, size),) -> Raylib.disc(c, size + 2, DARK), body)
    foreach(((c, size),) -> Raylib.disc(c, size, BALLOON), body)
    Raylib.disc(at + Point(-0.35r, -0.45r), 0.2r, CARD)
    return nothing
end

# A flag hanging in the middle of the gap, and a dashed line across it.
function draw(opening::Opening, view::View, solved::Bool; flag=flag_scale(view))
    color = solved ? GREEN : FAINT
    left = to_canvas(view, Point(opening.x - opening.width / 2, opening.y))
    for k in 0:2:floor(Int, opening.width / 8) - 1
        Raylib.line(left + Point(8k, 0), left + Point(8k + 6, 0), 2.0, color)
    end
    draw_flag(to_canvas(view, Point(opening.x, opening.y)), 44 * flag, solved, flag)
    return nothing
end

function draw(spikes::Spikes, view::View)
    from, to = (to_canvas(view, p) for p in spike_points(spikes))
    # Spikes below the ceiling hang from it on a chain.
    top = to_canvas(view, Point(spikes.x, view.world.y))
    middle_of_base = to_canvas(view, middle(spikes))
    top.y < middle_of_base.y && Raylib.line(top, middle_of_base, 2.0, FAINT)
    count = max(1, round(Int, spikes.length / SPIKE_HEIGHT))
    width = spikes.length / count
    base = -SPIKE_HEIGHT
    for k in 0:(count - 1)
        tip = from + Point((k + 0.5) * width, 0)
        Raylib.line(tip, from + Point(k * width, base), 2.5, STEEL_EDGE)
        Raylib.line(tip, from + Point((k + 1) * width, base), 2.5, STEEL_EDGE)
    end
    Raylib.line(from + Point(0, base), to + Point(0, base), 4.0, STEEL_EDGE)
    return nothing
end
