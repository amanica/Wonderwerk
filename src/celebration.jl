# Confetti falls over the window when a puzzle is solved. Where each piece is depends only on the time.

struct Confetto
    # On the screen.
    at::Point
    angle::Float64
    # Pieces with the same number have the same colour.
    color::Int
end

const CONFETTI = 150
const CONFETTI_COLORS = 5

# Scattered evenly between 0 and 1, but without a visible pattern.
scattered(index::Int, stride::Float64) = mod(index * stride, 1.0)

"    confetti(game)\n\nThe pieces that are falling now; none once all have passed the bottom of the window."
function confetti(game::Game)
    pieces = Confetto[]
    workbench = game.workbench
    (workbench === nothing || !is_solved(workbench)) && return pieces
    width, height = game.window.x, game.window.y
    for index in 1:CONFETTI
        falling = game.celebrated - scattered(index, 0.414214)
        falling < 0 && continue
        y = -10 + falling * height * (0.4 + 0.3 * scattered(index, 0.732051))
        y > height + 10 && continue
        x = width * scattered(index, 0.618034) + 18 * sin(3 * falling + index)
        push!(pieces, Confetto(Point(x, y), index + 4 * falling, mod1(index, CONFETTI_COLORS)))
    end
    return pieces
end

const CROWN_BURST_SECONDS = 1.5
const CROWN_BURST_START = 20.0

"    crown_burst(game)\n\nThe size of the crown that grows out of the middle of the screen when the bonus is earned; 0 when none."
function crown_burst(game::Game)
    workbench = game.workbench
    (workbench === nothing || !has_earned_bonus(workbench)) && return 0.0
    part = game.celebrated / CROWN_BURST_SECONDS
    part > 1 && return 0.0
    # Slow at first, so that it is seen, then fast until it is past the corners.
    return CROWN_BURST_START + part^2 * distance(game.window, Point(0, 0))
end
