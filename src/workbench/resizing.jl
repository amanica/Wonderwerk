# A plank or brick becomes longer or shorter when one of its ends is dragged; the other end stays in place.

const LENGTH_STEP = 20.0
const SHORTEST = 40.0
const LONGEST = 600.0

longest(::Ramp) = LONGEST
longest(::Brick) = BRICK_WIDTH

can_resize(::Union{Ramp,Brick}) = true
can_resize(::Union{Ball,Seesaw}) = false

const HANDLE_RADIUS = 10.0
# Just past the end, so that the plank itself can still be grabbed.
const HANDLE_GAP = 16.0

"    end_handles(workbench)\n\nWhere on the screen the ends of the plank under the mouse can be dragged: left, then right."
function end_handles(workbench::Workbench)
    named = workbench.pointed
    has_control(workbench, RESIZING) || return Point[]
    (named === nothing || !can_resize(named.part)) && return Point[]
    return end_handles(workbench.view, shown_part(workbench, named))
end
function end_handles(view::View, plank::Union{Ramp,Seesaw,Brick})
    left, right = ends(plank)
    gap = HANDLE_GAP / view.zoom * direction(plank.angle)
    return [to_screen(view, left - gap), to_screen(view, right + gap)]
end
end_handles(::View, ::Ball) = Point[]

function handle_at(workbench::Workbench, at::Point)
    contains(board(workbench.view), at) || return nothing
    tool_at(workbench, at) == NO_TOOL || return nothing
    return target_at(workbench, end_handles(workbench), at, HANDLE_RADIUS + 2)
end

# `at` is in the world.
function grab_end!(workbench::Workbench, named::Named, is_right::Bool, at::Point)
    rewind!(workbench)
    left, right = ends(named.part)
    tip, outward = is_right ? (right, right - left) : (left, left - right)
    grip = dot(at - tip, outward) / named.part.length
    workbench.stretch = Stretch(named, is_right, grip)
    return nothing
end

# The end at `anchor` stays where it is.
function set_length!(plank::Union{Ramp,Brick}, length::Float64, anchor::Point, outward::Point)
    plank.length = length
    place!(plank, anchor + length / 2 * outward)
    return nothing
end

function stretch_to!(workbench::Workbench, stretch::Stretch, to::Point)
    plank = stretch.named.part
    left, right = ends(plank)
    anchor = stretch.is_right ? left : right
    outward = (stretch.is_right ? 1 : -1) * direction(plank.angle)
    wanted = dot(to - anchor, outward) - stretch.grip
    wanted ≈ plank.length && return nothing
    length = clamp(LENGTH_STEP * round(wanted / LENGTH_STEP), SHORTEST, longest(plank))
    # With its middle outside the world, the plank would be out of reach.
    world = workbench.view.world
    is_inside(length) = contains(Area(0, 0, world.x, world.y), anchor + length / 2 * outward)
    while length > SHORTEST && !is_inside(length)
        length -= LENGTH_STEP
    end
    before = plank.length
    set_length!(plank, length, anchor, outward)
    # It stops at whatever is in the way.
    while length > before && !fits(workbench, stretch.named)
        length = max(before, length - LENGTH_STEP)
        set_length!(plank, length, anchor, outward)
    end
    length == before && return nothing
    achieve!(workbench, RESIZED)
    return nothing
end

# Returns whether the plank got exactly this length.
function resize_right_end!(workbench::Workbench, named::Named, length::Float64)
    plank = named.part
    has_control(workbench, RESIZING) && can_resize(plank) || return false
    left, right = ends(plank)
    grab_end!(workbench, named, true, right)
    drag!(workbench, left + length * direction(plank.angle))
    release!(workbench)
    return plank.length == length
end
