# Returns the height at which the text ends.
function draw_wrapped(words::String, x, y, width, size, color::Raylib.Color)
    line = ""
    for word in split(words, ' ')
        longer = isempty(line) ? String(word) : string(line, " ", word)
        if Raylib.text_width(longer, size) > width && !isempty(line)
            Raylib.text(line, x, y, size, color)
            y += size + 4
            line = String(word)
        else
            line = longer
        end
    end
    Raylib.text(line, x, y, size, color)
    return y + size + 4
end

function draw_button(area::Area, mouse::Point)
    Raylib.box(area.x, area.y, area.width, area.height, DARK)
    color = contains(area, mouse) ? GLOW : CARD
    Raylib.box(area.x + 2, area.y + 2, area.width - 4, area.height - 4, color)
    return nothing
end

function draw_text_button(area::Area, words::String, mouse::Point)
    draw_button(area, mouse)
    x = middle_of(area).x - Raylib.text_width(words, 20) / 2
    Raylib.text(words, x, middle_of(area).y - 9, 20, DARK)
    return nothing
end

function draw_play_button(workbench::Workbench, mouse::Point)
    draw_button(PLAY_BUTTON, mouse)
    at = middle_of(PLAY_BUTTON)
    if is_running(workbench) && !is_paused(workbench)
        Raylib.box(at.x - 11, at.y - 12, 8, 24, DARK)
        Raylib.box(at.x + 3, at.y - 12, 8, 24, DARK)
    else
        for k in 0:20
            Raylib.box(at.x - 9 + k, at.y - 12 + 0.6k, 1, 24 - 1.2k, GREEN)
        end
    end
    return nothing
end

function draw_reset_button(mouse::Point)
    draw_button(RESET_BUTTON, mouse)
    at = middle_of(RESET_BUTTON)
    Raylib.box(at.x - 14, at.y - 12, 4, 24, DARK)
    for k in 0:18
        Raylib.box(at.x - 8 + k, at.y - 0.65k, 1, 1.3k + 1, DARK)
    end
    return nothing
end

function draw_tooltip(words::String, mouse::Point, window::Point)
    isempty(words) && return nothing
    width = Raylib.text_width(words, 20) + 16
    x = clamp(mouse.x + 14, 0, window.x - width)
    y = clamp(mouse.y + 22, 0, window.y - 28)
    Raylib.box(x, y, width, 28, DARK)
    Raylib.text(words, x + 8, y + 5, 20, CARD)
    return nothing
end
