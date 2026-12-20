"A position or a direction on the screen. `y` points down."
struct Point
    x::Float64
    y::Float64
end

Base.:+(a::Point, b::Point) = Point(a.x + b.x, a.y + b.y)
Base.:-(a::Point, b::Point) = Point(a.x - b.x, a.y - b.y)
Base.:*(s::Real, p::Point) = Point(s * p.x, s * p.y)

dot(a::Point, b::Point) = a.x * b.x + a.y * b.y
distance(a::Point, b::Point) = hypot(a.x - b.x, a.y - b.y)
direction(angle::Real) = Point(cos(angle), sin(angle))
