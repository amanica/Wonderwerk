mix(a::UInt8, b::UInt8, part::Float64) = round(UInt8, a + part * (Float64(b) - a))
mix(a::Raylib.Color, b::Raylib.Color, part::Float64) = Raylib.Color(
    mix(a.red, b.red, part), mix(a.green, b.green, part), mix(a.blue, b.blue, part), 0xff
)

const PULSE_SECONDS = 1.2

function next_button_color(game::Game)
    is_next_highlighted(game) || return CARD
    return mix(FRESH_GREEN, CARD, 0.5 - 0.5 * cos(2pi * game.celebrated / PULSE_SECONDS))
end

confetto_color(number::Int) =
    number == 1 ? RED : number == 2 ? GREEN : number == 3 ? GLOW : number == 4 ? BLUE : ORANGE

function draw_confetti(game::Game)
    for piece in confetti(game)
        half = 6 * direction(piece.angle)
        # Pieces look thinner as they turn over.
        thickness = 2 + 5 * abs(cos(2 * piece.angle))
        Raylib.line(piece.at - half, piece.at + half, thickness, confetto_color(piece.color))
    end
    return nothing
end
