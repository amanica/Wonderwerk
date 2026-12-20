# Confetti falls over the window when a quest is solved. Where each piece is depends only on the time.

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
