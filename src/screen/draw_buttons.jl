# Returns the height at which the text ends.
function draw_wrapped(words::String, x, y, width, size, color::Raylib.Color)
    for line in wrapped(words, width, size)
        Raylib.text(line, x, y, size, color)
        y += size + 4
    end
    return y
end

"The lines `words` take up in a column `width` wide."
function wrapped(words::String, width, size)
    lines, line = String[], ""
    for word in split(words, ' ')
        longer = isempty(line) ? String(word) : string(line, " ", word)
        if Raylib.text_width(longer, size) > width && !isempty(line)
            push!(lines, line)
            line = String(word)
        else
            line = longer
        end
    end
    push!(lines, line)
    return lines
end

wrapped_height(words::String, width, size) = length(wrapped(words, width, size)) * (size + 4)

# How far shadows fall, down and to the right, and how round the corners of buttons and cards are.
const SHADOW_OFFSET = Point(3, 4)
const CORNER = 8.0

function draw_card(area::Area, color::Raylib.Color; has_shadow=true)
    at = Point(area.x, area.y) + SHADOW_OFFSET
    has_shadow && Raylib.rounded_box(at.x, at.y, area.width, area.height, CORNER, SHADOW)
    Raylib.rounded_box(area.x, area.y, area.width, area.height, CORNER, color)
    return nothing
end

function draw_button(area::Area, mouse::Point, usual::Raylib.Color=CARD)
    draw_card(area, DARK)
    color = contains(area, mouse) ? GLOW : usual
    Raylib.rounded_box(area.x + 2, area.y + 2, area.width - 4, area.height - 4, CORNER - 2, color)
    return nothing
end

# Outlined in blue under the mouse instead of filled with yellow, which would hide a lit crown.
function draw_puzzle_card(card::Area, mouse::Point)
    is_pointed = contains(card, mouse)
    draw_card(card, is_pointed ? SELECTION : DARK)
    edge = is_pointed ? 4 : 2
    Raylib.rounded_box(card.x + edge, card.y + edge, card.width - 2 * edge, card.height - 2 * edge, CORNER - edge, CARD)
    return nothing
end

# A button that does nothing now does not light up, and its words are faint.
function draw_text_button(area::Area, words::String, mouse::Point, usual::Raylib.Color=CARD; is_enabled::Bool=true)
    draw_button(area, is_enabled ? mouse : Point(-1, -1), usual)
    x = middle_of(area).x - Raylib.text_width(words, 20) / 2
    Raylib.text(words, x, middle_of(area).y - 9, 20, is_enabled ? DARK : FAINT)
    return nothing
end

# An arrow bending over to the left, or with `way` 1 to the right; faint when there is nothing to go to.
function draw_undo_button(area::Area, mouse::Point, way::Int, is_enabled::Bool)
    draw_button(area, is_enabled ? mouse : Point(-1, -1))
    ink, at = is_enabled ? DARK : FAINT, middle_of(area) + Point(0, 3)
    bend = [at + Point(-way * 7 * cos(t), -7 * sin(t)) for t in range(0, π; length=9)]
    foreach(k -> Raylib.line(bend[k], bend[k+1], 3.0, ink), 1:length(bend)-1)
    tip = last(bend)
    a, b, c = tip + Point(0, 6), tip + Point(-5, -2), tip + Point(5, -2)
    Raylib.triangle(a, b, c, ink)
    Raylib.triangle(a, c, b, ink)
    return nothing
end

function draw_play_button(workbench::Workbench, mouse::Point)
    draw_button(PLAY_BUTTON, mouse)
    at = middle_of(PLAY_BUTTON)
    if can_pause(workbench)
        Raylib.box(at.x - 19, at.y - 21, 14, 42, DARK)
        Raylib.box(at.x + 5, at.y - 21, 14, 42, DARK)
    else
        for k in 0:38
            Raylib.box(at.x - 17 + k, at.y - 22 + 0.58k, 1, 44 - 1.16k, GREEN)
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

function draw_close_button(mouse::Point, usual::Raylib.Color)
    draw_button(CLOSE_BUTTON, mouse, usual)
    at = middle_of(CLOSE_BUTTON)
    Raylib.line(at + Point(-7, -7), at + Point(7, 7), 3.0, DARK)
    Raylib.line(at + Point(-7, 7), at + Point(7, -7), 3.0, DARK)
    return nothing
end

# Filled up to the speed, with a blue knob because it can be dragged.
function draw_speed_slider(workbench::Workbench)
    area = SPEED_SLIDER
    steps = trailing_zeros(speed(workbench))
    knob = area.x + 10 + steps * (area.width - 20) / FASTEST_STEP
    y = area.y + area.height - 8
    words = string("×", speed(workbench))
    Raylib.text(words, middle_of(area).x - Raylib.text_width(words, 20) / 2, area.y, 20, DARK)
    Raylib.box(area.x, y - 2, area.width, 4, FAINT)
    Raylib.box(area.x, y - 2, knob - area.x, 4, DARK)
    Raylib.disc(Point(knob, y), 8.0, DARK)
    Raylib.disc(Point(knob, y), 6.0, CARD)
    return nothing
end

function draw_tooltip(words::String, mouse::Point, window::Point)
    isempty(words) && return nothing
    width = Raylib.text_width(words, 20) + 16
    x = clamp(mouse.x + 14, 0, window.x - width)
    # Above the mouse near the bottom, so that it does not hide what it explains.
    y = mouse.y + 50 > window.y ? mouse.y - 52 : mouse.y + 22
    draw_card(Area(x, y, width, 28), DARK)
    Raylib.text(words, x + 8, y + 5, 20, CARD)
    return nothing
end

function draw_zoom_buttons(view::View, mouse::Point)
    for action in (ZOOM_OUT, SHOW_ALL, ZOOM_IN)
        area = zoom_button(view, action)
        draw_button(area, mouse)
        at = middle_of(area)
        if action == SHOW_ALL
            Raylib.box(at.x - 10, at.y - 7, 20, 14, DARK)
            Raylib.box(at.x - 8, at.y - 5, 16, 10, contains(area, mouse) ? GLOW : CARD)
        else
            Raylib.box(at.x - 7, at.y - 1, 14, 3, DARK)
            action == ZOOM_IN && Raylib.box(at.x - 1, at.y - 7, 3, 15, DARK)
        end
    end
    return nothing
end

"A dialog's card with its title, close button and scroll bar; blue where it can be dragged."
function draw_dialog(d::Dialog, shown::Area, count::Int, mouse::Point)
    area = dialog_area(d, shown)
    is_lit = is_dialog_lit(d, shown, mouse)
    draw_card(area, is_lit ? SELECTION : DARK)
    edge = is_lit ? 3 : 2
    Raylib.rounded_box(area.x + edge, area.y + edge, area.width - 2edge, area.height - 2edge, CORNER - edge, PANEL)
    Raylib.text(d.title, area.x + 12, area.y + 10, 20, DARK)
    close = dialog_close(d, shown)
    draw_button(close, mouse, CARD)
    at = middle_of(close)
    Raylib.line(at + Point(-6, -6), at + Point(6, 6), 3.0, DARK)
    Raylib.line(at + Point(-6, 6), at + Point(6, -6), 3.0, DARK)
    bar = dialog_scroll_bar(d, shown, count)
    if bar !== nothing
        Raylib.rounded_box(bar.x, bar.y, bar.width, bar.height, 4, FAINT)
        knob = dialog_knob(d, shown, count, bar)
        Raylib.rounded_box(knob.x, knob.y, knob.width, knob.height, 4, DARK)
    end
    return nothing
end
