# Parts cannot overlap. One that is dropped a little into another slides out of it.

# Nothing may lie against the crown, so only what moves can touch it.
const CROWN_ROOM = 8.0
# Less than anyone can see.
const OVERLAP_SLACK = 0.5
const LONGEST_SLIDE = 30.0
# Sliding out of one part may push it into the next, and so on.
const SLIDES = 12

# Everything that `named` may not overlap, as arranged.
function obstacles(workbench::Workbench, named::Named)
    fixed = workbench.puzzle.fixed
    found = Outline[]
    foreach(part -> append!(found, outlines(part)), fixed.floors)
    foreach(part -> append!(found, outlines(part)), fixed.balls)
    foreach(part -> append!(found, outlines(part)), fixed.ramps)
    foreach(part -> append!(found, outlines(part)), fixed.seesaws)
    foreach(part -> append!(found, outlines(part)), fixed.bricks)
    foreach(part -> append!(found, outlines(part)), fixed.baskets)
    foreach(part -> append!(found, outlines(part)), fixed.balloons)
    foreach(part -> append!(found, outlines(part)), fixed.spikes)
    foreach(part -> append!(found, outlines(part)), fixed.props)
    for other in workbench.placed
        other === named || append!(found, outlines(other.part))
    end
    crown = bonus_crown(workbench.puzzle.bonus)
    crown === nothing || push!(found, crown_outline(crown, crown_size(workbench.puzzle.bonus), CROWN_ROOM))
    return found
end

# The way out of what `part` overlaps most; nothing when it fits.
function deepest_way_out(part::Movable, others::Vector{Outline})
    deepest, way = OVERLAP_SLACK, nothing
    for own in outlines(part), other in others
        out = way_out(own, other)
        out === nothing && continue
        depth = distance(out, Point(0, 0))
        depth > deepest && ((deepest, way) = (depth, out))
    end
    return way
end

"How far `part` must move to lie wholly inside the world; nothing when it already does."
function way_inside(part::Movable, world::Point)
    found = outlines(part)
    low(f) = minimum(o -> minimum(c -> f(c), o.corners) - o.radius, found)
    high(f) = maximum(o -> maximum(c -> f(c), o.corners) + o.radius, found)
    way = Point(max(0, -low(c -> c.x)) - max(0, high(c -> c.x) - world.x), max(0, -low(c -> c.y)) - max(0, high(c -> c.y) - world.y))
    return distance(way, Point(0, 0)) > OVERLAP_SLACK ? way : nothing
end

"    overlaps(workbench)

Whether the held part is in the way of another part, or hangs over the edge of the world."
function overlaps(workbench::Workbench)
    held = workbench.held
    held === nothing && return false
    way_inside(held.part, workbench.puzzle.world) === nothing || return true
    return deepest_way_out(held.part, obstacles(workbench, held)) !== nothing
end

"Whether `part` covers or touches the crown of the bonus goal."
function overlaps_crown(workbench::Workbench, part::Movable)
    crown = bonus_crown(workbench.puzzle.bonus)
    crown === nothing && return false
    mark = crown_outline(crown, crown_size(workbench.puzzle.bonus), CROWN_ROOM)
    return deepest_way_out(part, [mark]) !== nothing
end

fits(workbench::Workbench, named::Named) =
    deepest_way_out(named.part, obstacles(workbench, named)) === nothing

# Slides a part to the nearest place where it fits. Returns false, and leaves it, if that is too far.
# A part over the edge first comes inside, however far, and then slides out of others from there.
function slide_to_fit!(workbench::Workbench, named::Named)
    part, others = named.part, obstacles(workbench, named)
    from, world = middle(part), workbench.view.world
    inside = way_inside(part, world)
    inside === nothing || place!(part, from + inside)
    start = middle(part)
    for _ in 1:SLIDES
        way = something(deepest_way_out(part, others), way_inside(part, world), Some(nothing))
        way === nothing && return true
        place!(part, middle(part) + way)
        distance(middle(part), start) > LONGEST_SLIDE && break
    end
    place!(part, from)
    return false
end
