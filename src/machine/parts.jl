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

"A loose brick with its middle at `x`, `y`. It can be shorter than normal, never longer."
mutable struct Brick <: Part
    x::Float64
    y::Float64
    angle::Float64


    length::Float64
end
Brick(x, y, angle) = Brick(x, y, angle, BRICK_WIDTH)
Base.copy(b::Brick) = Brick(b.x, b.y, b.angle, b.length)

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
