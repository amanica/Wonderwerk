"Something a player can put in a [`Machine`](@ref)."
abstract type Part end

"A level surface that nothing falls through. `height` is measured upwards from the bottom of the world."
struct Floor <: Part
    height::Float64
end

"A ball with its centre at `x`, `y`."
mutable struct Ball <: Part
    x::Float64
    y::Float64
    radius::Float64
    angle::Float64
end
Ball(x, y, radius) = Ball(x, y, radius, 0)
Base.copy(b::Ball) = Ball(b.x, b.y, b.radius, b.angle)

"What a plank is made of."
@enum Material WOOD STEEL

# Wood gives way a little, so that a brick survives landing on it.
is_hard(material::Material) = material == STEEL

"A fixed, sloping plank with its middle at `x`, `y`."
mutable struct Ramp <: Part
    x::Float64
    y::Float64
    angle::Float64
    length::Float64
    material::Material
end
Ramp(x, y, angle, length) = Ramp(x, y, angle, length, WOOD)
Base.copy(r::Ramp) = Ramp(r.x, r.y, r.angle, r.length, r.material)

"A plank that turns around its middle at `x`, `y`."
mutable struct Seesaw <: Part
    x::Float64
    y::Float64
    angle::Float64
    length::Float64
end
Base.copy(s::Seesaw) = Seesaw(s.x, s.y, s.angle, s.length)

"""
A loose brick with its middle at `x`, `y`. It can be shorter than normal, never longer. A wedge is a brick
cut from corner to corner: lying flat, its slope rises to the right.
"""
mutable struct Brick <: Part
    x::Float64
    y::Float64
    angle::Float64
    length::Float64
    is_wedge::Bool
end
Brick(x, y, angle) = Brick(x, y, angle, BRICK_WIDTH, false)
Brick(x, y, angle, length) = Brick(x, y, angle, length, false)
Base.copy(b::Brick) = Brick(b.x, b.y, b.angle, b.length, b.is_wedge)

const BRICK_WIDTH = 80.0
const BRICK_HEIGHT = 40.0

middle(part::Union{Ball,Ramp,Seesaw,Brick}) = Point(part.x, part.y)

function ends(part::Union{Ramp,Seesaw})
    half = part.length / 2 * direction(part.angle)
    return (middle(part) - half, middle(part) + half)
end

"A square piece of a broken brick."
mutable struct Rubble <: Part
    x::Float64
    y::Float64
    angle::Float64
    size::Float64
end

middle(piece::Rubble) = Point(piece.x, piece.y)

# The middles of its short sides.
"""
    brick_shape(brick, up=1)

The corners of a brick lying flat with its middle at the origin, anticlockwise from the bottom left. An `up`
of -1 turns it upside down, as on the screen, where y points down.
"""
function brick_shape(brick::Brick, up::Real=1)
    half = Point(brick.length / 2, up * BRICK_HEIGHT / 2)
    low_left, low_right, high_right = Point(-half.x, -half.y), Point(half.x, -half.y), half
    return brick.is_wedge ? [low_left, low_right, high_right] : [low_left, low_right, high_right, Point(-half.x, half.y)]
end

"    brick_corners(brick, up=1)\n\nWhere the corners of a brick are, as `brick_shape` lists them."
function brick_corners(brick::Brick, up::Real=1)
    along = direction(brick.angle)
    across = Point(-along.y, along.x)
    return [middle(brick) + c.x * along + c.y * across for c in brick_shape(brick, up)]
end

function ends(brick::Brick)
    half = brick.length / 2 * direction(brick.angle)
    return (middle(brick) - half, middle(brick) + half)
end

"An open basket to catch balls, with the middle of its bottom at `x`, `y`."
struct Basket <: Part
    x::Float64
    y::Float64
    width::Float64
    height::Float64
end

function sides(b::Basket)
    left, right = Point(b.x - b.width / 2, b.y), Point(b.x + b.width / 2, b.y)
    up = Point(0, b.height)
    return ((left + up, left), (left, right), (right, right + up))
end

holds(basket::Basket, ball::Ball) =
    abs(ball.x - basket.x) < basket.width / 2 && 0 < ball.y - basket.y < basket.height

"A balloon that rises, with its middle at `x`, `y`."
mutable struct Balloon <: Part
    x::Float64
    y::Float64
    radius::Float64
end

middle(b::Balloon) = Point(b.x, b.y)
Base.copy(b::Balloon) = Balloon(b.x, b.y, b.radius)

"Where a balloon has to rise through: the middle of the gap is at `x`, `y`."
struct Opening <: Part
    x::Float64
    y::Float64
    width::Float64
end

# Whether a balloon that has its middle at `at` is past the opening.
is_through(opening::Opening, at::Point) = at.y > opening.y && abs(at.x - opening.x) < opening.width / 2

"""
A drawn object of the theme, with the middle of its bottom at `x`, `y`. A solid one is in the way like a
fixed part; one that is not is only to look at.
"""
struct Prop <: Part
    x::Float64
    y::Float64
    width::Float64
    height::Float64
    # The name of a drawing in an adventure's props folder, as `adventure/name`.
    picture::String
    is_solid::Bool
    # Anticlockwise, around its middle.
    angle::Float64
end
Prop(x, y, width, height, picture, is_solid) = Prop(x, y, width, height, picture, is_solid, 0.0)

middle(p::Prop) = Point(p.x, p.y + p.height / 2)

function corners(p::Prop)
    left, right = p.x - p.width / 2, p.x + p.width / 2
    upright = [Point(left, p.y), Point(right, p.y), Point(right, p.y + p.height), Point(left, p.y + p.height)]
    p.angle == 0 && return upright
    at, (c, s) = middle(p), (cos(p.angle), sin(p.angle))
    return [at + Point(c * (q.x - at.x) - s * (q.y - at.y), s * (q.x - at.x) + c * (q.y - at.y)) for q in upright]
end

"A row of steel spikes that pops a balloon, pointing down, with the middle of their base at `x`, `y`."
struct Spikes <: Part
    x::Float64
    y::Float64
    length::Float64
end

const SPIKE_HEIGHT = 12.0
# Spikes are as solid as a steel plank just as thick, so that their points are its underside.
const SPIKES_MIDDLE = Point(0, SPIKE_HEIGHT / 2)

middle(s::Spikes) = Point(s.x, s.y)

# The line through the points of the spikes.
spike_points(s::Spikes) = (Point(s.x - s.length / 2, s.y - SPIKE_HEIGHT), Point(s.x + s.length / 2, s.y - SPIKE_HEIGHT))

function pops(spikes::Spikes, balloon::Balloon)
    from, to = spike_points(spikes)
    across = max(abs(balloon.x - spikes.x) - spikes.length / 2, 0.0)
    return hypot(across, from.y - balloon.y) < balloon.radius + 1
end
