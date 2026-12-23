# While the machine runs, the view glides along with one ball until that stops, then with another.

# The view flies like a drone: the further the ball is from the middle of the board, the harder it
# speeds up. From this part of the way to the edge on, it does all it can.
const HURRIED = 0.7
# How eagerly the view catches up, and how soon it comes to rest without a push, per second.
const EAGERNESS = 2.5
const DRAG = 1.2
# The seconds it takes to lean into a movement.
const LEANING = 0.1
# The most speed for each pixel that is left to the edge of the world, and how firmly it slows down.
const APPROACH = 3.0
const BRAKING = 10.0
# In one go; a longer step would overshoot.
const LONGEST_GLIDE = 0.05

"    scroll!(workbench, by)\n\nScroll by hand. The view then stays where it is until the player has done nothing for a while."
function scroll!(workbench::Workbench, by::Point)
    by == Point(0, 0) && return nothing
    workbench.quiet = 0.0
    scroll!(workbench.view, by)
    return nothing
end

# The part of the way that is left after a second is exp(-WHEEL_HASTE).
const WHEEL_HASTE = 12.0

"    scroll_smoothly!(workbench, by)\n\nScroll by hand, but glide there in the frames that follow."
function scroll_smoothly!(workbench::Workbench, by::Point)
    by == Point(0, 0) && return nothing
    view = workbench.view
    workbench.quiet = 0.0
    # Nothing is saved up past the edge of the world, so that turning back works at once.
    workbench.to_scroll =
        corner_within_world(view, view.corner + workbench.to_scroll + by) - view.corner
    return nothing
end

function glide_on!(workbench::Workbench, seconds::Real)
    left = workbench.to_scroll
    left == Point(0, 0) && return nothing
    is_nearly_there = workbench.view.zoom * distance(left, Point(0, 0)) < 0.5
    step = is_nearly_there ? left : (1 - exp(-WHEEL_HASTE * seconds)) * left
    scroll!(workbench.view, step)
    workbench.to_scroll = left - step
    return nothing
end

function is_worth_following(workbench::Workbench, machine::Machine, index::Int)
    ball = machine.parts.balls[index]
    return !is_ball_still(machine, index) && 0 <= ball.x <= workbench.puzzle.world.x
end

# The number of the ball to follow. When none moves, the view stays with the last one.
function followed_ball(workbench::Workbench, machine::Machine)
    all_balls = eachindex(machine.parts.balls)
    current = workbench.followed
    is_known = current in all_balls
    is_known && is_worth_following(workbench, machine, current) && return current
    moving = findfirst(index -> is_worth_following(workbench, machine, index), all_balls)
    moving === nothing || return moving
    is_inside = is_known && 0 <= machine.parts.balls[current].x <= workbench.puzzle.world.x
    return is_inside ? current : nothing
end

# Goes from 0 to 1 without a kink.
function ease(x::Float64)
    x = clamp(x, 0.0, 1.0)
    return x^2 * (3 - 2x)
end

# In one direction: `off` is how far the ball is from the middle of the board, `half` how far the edge
# is, and `to_go` how far the view can and should move.
function wanted_push(off, half, to_go, ball_speed, glide)
    is_at_edge_of_world = to_go != off
    hurry = is_at_edge_of_world ? 1.0 : ease(abs(off) / half / HURRIED)
    speed = is_at_edge_of_world ? 0.0 : ball_speed
    pull = EAGERNESS^2 * to_go + 2 * EAGERNESS * (speed - glide)
    return hurry * pull - (1 - hurry) * DRAG * glide
end

# `back` and `ahead` are how far the view can still go, down or left and up or right.
function with_brakes(push, glide, back, ahead)
    glide > APPROACH * ahead && return min(push, BRAKING * (APPROACH * ahead - glide))
    glide < -APPROACH * back && return max(push, BRAKING * (-APPROACH * back - glide))
    return push
end

function wanted_push(view::View, at::Point, speed::Point, glide::Point)
    middle_of_board = middle_of(board(view))
    off = at - to_world(view, middle_of_board)
    half = 1 / view.zoom * middle_of_board
    reached = corner_within_world(view, view.corner + off)
    # Exactly `off` where the world goes on, so that rounding does not look like its edge.
    to_go(wish, now, can) = abs(can - now - wish) < 1e-6 ? wish : can - now
    x = wanted_push(off.x, half.x, to_go(off.x, view.corner.x, reached.x), speed.x, glide.x)
    y = wanted_push(off.y, half.y, to_go(off.y, view.corner.y, reached.y), speed.y, glide.y)
    back = view.corner - corner_within_world(view, view.corner - view.world)
    ahead = corner_within_world(view, view.corner + view.world) - view.corner
    return Point(
        with_brakes(x, glide.x, back.x, ahead.x), with_brakes(y, glide.y, back.y, ahead.y)
    )
end

"    follow!(workbench, seconds)\n\nLet the view glide on after the wheel, or fly after a ball if the level does not fit."
function follow!(workbench::Workbench, seconds::Real)
    # In real time, however fast the machine runs.
    waited = seconds / speed(workbench)
    wait_for_hint!(workbench, waited)
    workbench.quiet += waited
    workbench.since_tap += waited
    # Otherwise the board would slip away under the finger, or the view from where the minimap is held.
    workbench.press === nothing && workbench.tool != MAP || return nothing
    glide_on!(workbench, seconds)
    machine, view = workbench.machine, workbench.view
    fits = !can_scroll_up(view) && !can_scroll_across(view)
    if machine === nothing || workbench.is_paused || workbench.quiet < QUIET || fits
        workbench.glide = Point(0, 0)
        workbench.push = Point(0, 0)
        return nothing
    end
    wanted = -DRAG * workbench.glide
    index = followed_ball(workbench, machine)
    if index !== nothing
        workbench.followed = index
        pace = velocity(machine.world, machine.ball_bodies[index])
        wanted = wanted_push(view, middle(machine.parts.balls[index]), pace, workbench.glide)
        wanted = ease((workbench.quiet - QUIET) / PICKING_UP) * wanted
    end
    workbench.push += (1 - exp(-seconds / LEANING)) * (wanted - workbench.push)
    workbench.glide += seconds * workbench.push
    before = view.corner
    scroll!(view, seconds * workbench.glide)
    # The edge of the world may have stopped it.
    seconds > 0 && (workbench.glide = 1 / seconds * (view.corner - before))
    return nothing
end
