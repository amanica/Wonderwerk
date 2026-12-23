# Where parts are solid, to keep them from overlapping while the player arranges them.

const FLOOR_REACH = 10_000.0

"Every place within `radius` of the area between `corners`."
struct Outline
    corners::Vector{Point}
    radius::Float64
end

function block(at::Point, angle::Float64, length::Float64, height::Float64)
    along = length / 2 * direction(angle)
    up = height / 2 * Point(-sin(angle), cos(angle))
    return Outline([at - along - up, at + along - up, at + along + up, at - along + up], 0.0)
end

outlines(b::Ball) = [Outline([middle(b)], b.radius)]
outlines(r::Ramp) = [Outline(collect(ends(r)), THICKNESS / 2)]
outlines(s::Seesaw) = [block(middle(s), s.angle, s.length, THICKNESS)]
outlines(b::Brick) = [block(middle(b), b.angle, b.length, BRICK_HEIGHT)]
outlines(b::Basket) = [Outline([from, to], THICKNESS / 2) for (from, to) in sides(b)]
outlines(b::Balloon) = [Outline([middle(b)], b.radius)]
function outlines(s::Spikes)
    from, to = spike_points(s)
    return [Outline([from + SPIKES_MIDDLE, to + SPIKES_MIDDLE], SPIKE_HEIGHT / 2 + 1)]
end
outlines(p::Prop) = p.is_solid ? [Outline(corners(p), 0.0)] : Outline[]
outlines(r::Rubble) = [block(middle(r), r.angle, r.size, r.size)]
outlines(f::Floor) =
    [block(Point(0, f.height - FLOOR_REACH / 2), 0.0, 2 * FLOOR_REACH, FLOOR_REACH)]

const CROWN_SIZE = 10.0

crown_outline(at::Point, size::Float64=CROWN_SIZE, room::Float64=0.0) = Outline([at], size + room)

# From where to where the outline reaches in one direction.
function reach(outline::Outline, along::Point)
    places = Float64[dot(corner, along) for corner in outline.corners]
    return minimum(places) - outline.radius, maximum(places) + outline.radius
end

# The shortest way to move `a` so that it no longer overlaps `b`; nothing when they are apart.
function way_out(a::Outline, b::Outline)
    directions = Point[]
    for corners in (a.corners, b.corners), k in eachindex(corners)
        side = corners[mod1(k + 1, length(corners))] - corners[k]
        push!(directions, Point(-side.y, side.x))
    end
    for p in a.corners, q in b.corners
        push!(directions, q - p)
    end
    shortest, way = Inf, Point(0, 0)
    for wanted in directions
        size = distance(wanted, Point(0, 0))
        size < 1e-9 && continue
        along = 1 / size * wanted
        (a_from, a_to), (b_from, b_to) = reach(a, along), reach(b, along)
        for (depth, sign) in ((a_to - b_from, -1), (b_to - a_from, 1))
            depth <= 0 && return nothing
            depth < shortest && ((shortest, way) = (depth, sign * depth * along))
        end
    end
    return shortest == Inf ? nothing : way
end
