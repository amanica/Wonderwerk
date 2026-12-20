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

"A fixed, sloping plank with its middle at `x`, `y`."
mutable struct Ramp <: Part
    x::Float64
    y::Float64
    angle::Float64
    length::Float64
end
Base.copy(r::Ramp) = Ramp(r.x, r.y, r.angle, r.length)

"A plank that turns around its middle at `x`, `y`."
mutable struct Seesaw <: Part
    x::Float64
    y::Float64
    angle::Float64
    length::Float64
end
Base.copy(s::Seesaw) = Seesaw(s.x, s.y, s.angle, s.length)

middle(part::Union{Ball,Ramp,Seesaw}) = Point(part.x, part.y)

function ends(part::Union{Ramp,Seesaw})
    half = part.length / 2 * direction(part.angle)
    return (middle(part) - half, middle(part) + half)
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
