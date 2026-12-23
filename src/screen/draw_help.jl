function draw_help_button(mouse::Point)
    draw_button(HELP_BUTTON, mouse)
    at = middle_of(HELP_BUTTON)
    Raylib.text("?", at.x - Raylib.text_width("?", 20) / 2, at.y - 9, 20, DARK)
    return nothing
end

const HELP_KEYS_WIDTH = 330
const HELP_ROW = 26

# The help card, in the middle of the window over a haze that dims what is under it.
function draw_help(game::Game)
    window = game.window
    Raylib.box(0, 0, window.x, window.y, HELP_HAZE)
    width = min(window.x - 40, 860.0)
    inner = width - 48
    intro = reduce(vcat, [wrapped(line, inner, 20) for line in HELP_INTRO])
    rows = help_rows()
    height = 24 + 40 + 24 * length(intro) + 16 + HELP_ROW * length(rows) + 16
    area = Area((window.x - width) / 2, max(10.0, (window.y - height) / 2), width, height)
    draw_card(area, DARK)
    Raylib.rounded_box(area.x + 2, area.y + 2, area.width - 4, area.height - 4, CORNER - 2, CARD)
    left, y = area.x + 24, area.y + 24
    Raylib.text("How to play", left, y, 30, DARK)
    y += 40
    for line in intro
        Raylib.text(line, left, y, 20, DARK)
        y += 24
    end
    y += 16
    for (keys, does) in rows
        Raylib.text(keys, left, y, 20, FAINT)
        Raylib.text(does, left + HELP_KEYS_WIDTH, y, 20, DARK)
        y += HELP_ROW
    end
    return nothing
end
