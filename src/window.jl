const WIDTH = 1120
const HEIGHT = 640

const PAPER = Raylib.Color(245, 240, 225, 255)
const PANEL = Raylib.Color(226, 217, 196, 255)
const CARD = Raylib.Color(252, 249, 240, 255)
const WOOD = Raylib.Color(176, 112, 58, 255)
const WOOD_EDGE = Raylib.Color(110, 66, 32, 255)
const STEEL = Raylib.Color(120, 134, 148, 255)
const STEEL_EDGE = Raylib.Color(66, 78, 90, 255)
const RED = Raylib.Color(205, 60, 50, 255)
const DARK = Raylib.Color(40, 40, 45, 255)
const FAINT = Raylib.Color(120, 112, 98, 255)
const GREEN = Raylib.Color(50, 140, 70, 255)
const GLOW = Raylib.Color(255, 205, 70, 255)
const BLUE = Raylib.Color(40, 100, 190, 255)
const ORANGE = Raylib.Color(215, 110, 20, 255)
const GHOST = Raylib.Color(176, 112, 58, 110)

# --- Parts. Wood can be moved; steel with bolts is fixed. ---

function draw_plank(part::Union{Ramp,Seesaw}, is_fixed::Bool)
    from, to = ends(part)
    inset = 2 * direction(part.angle)
    Raylib.line(from, to, THICKNESS, is_fixed ? STEEL_EDGE : WOOD_EDGE)
    Raylib.line(from + inset, to - inset, THICKNESS - 4, is_fixed ? STEEL : WOOD)
    if is_fixed
        for bolt in (from + 6 * inset, to - 6 * inset)
            Raylib.disc(bolt, 4.0, STEEL_EDGE)
            Raylib.disc(bolt, 2.0, PAPER)
        end
    end
    return nothing
end

draw(ramp::Ramp, is_fixed::Bool) = draw_plank(ramp, is_fixed)

function draw(seesaw::Seesaw, is_fixed::Bool)
    at = middle(seesaw)
    edge = is_fixed ? STEEL_EDGE : WOOD_EDGE
    Raylib.line(at, at + Point(-16, 34), 6.0, edge)
    Raylib.line(at, at + Point(16, 34), 6.0, edge)
    Raylib.line(at + Point(-22, 34), at + Point(22, 34), 6.0, edge)
    draw_plank(seesaw, is_fixed)
    Raylib.disc(at, 6.0, DARK)
    return nothing
end

function draw(ball::Ball, ::Bool)
    at = middle(ball)
    Raylib.disc(at, ball.radius, DARK)
    Raylib.disc(at, ball.radius - 2, RED)
    Raylib.line(at, at + (ball.radius - 2) * direction(ball.angle), 3.0, DARK)
    return nothing
end

function draw(basket::Basket, solved::Bool)
    for (from, to) in sides(basket)
        Raylib.line(from, to, THICKNESS, solved ? GREEN : STEEL_EDGE)
    end
    return nothing
end

function draw(floor::Floor)
    Raylib.box(0, floor.height, BOARD.width, BOARD.height - floor.height, DARK)
    return nothing
end

glow(ball::Ball) = Raylib.disc(middle(ball), ball.radius + 5, GLOW)
function glow(plank::Union{Ramp,Seesaw})
    from, to = ends(plank)
    along = 5 * direction(plank.angle)
    Raylib.line(from - along, to + along, THICKNESS + 10, GLOW)
    return nothing
end

# --- Round buttons next to a part ---

function draw_turn_arrow(at::Point, clockwise::Bool, color::Raylib.Color)
    mirror = clockwise ? 1 : -1
    rim(angle) = at + Point(9 * mirror * cos(angle), 9 * sin(angle))
    first_angle, last_angle = deg2rad(150), deg2rad(400)
    for k in 0:11
        angle = first_angle + k / 12 * (last_angle - first_angle)
        Raylib.line(rim(angle), rim(angle + (last_angle - first_angle) / 12), 3.0, color)
    end
    along = Point(-mirror * sin(last_angle), cos(last_angle))
    across = Point(-along.y, along.x)
    tip = rim(last_angle) + 4 * along
    Raylib.line(tip, tip - 8 * along + 6 * across, 3.0, color)
    Raylib.line(tip, tip - 8 * along - 6 * across, 3.0, color)
    return nothing
end

function draw_put_back(at::Point, color::Raylib.Color)
    Raylib.line(at + Point(0, -10), at + Point(0, 2), 3.0, color)
    Raylib.line(at + Point(0, 4), at + Point(-5, -2), 3.0, color)
    Raylib.line(at + Point(0, 4), at + Point(5, -2), 3.0, color)
    Raylib.line(at + Point(-9, 2), at + Point(-9, 9), 3.0, color)
    Raylib.line(at + Point(9, 2), at + Point(9, 9), 3.0, color)
    Raylib.line(at + Point(-10, 9), at + Point(10, 9), 3.0, color)
    return nothing
end

# The turned ramp is shown faintly while the mouse is on a turn button.
function draw_preview(part::Movable, action::PartAction)
    (action == PUT_BACK || !(part isa Ramp)) && return nothing
    turned = copy(part)
    turned.angle += action == TURN_CLOCKWISE ? TURN_STEP : -TURN_STEP
    Raylib.line(ends(turned)..., THICKNESS, GHOST)
    return nothing
end

function draw_spots(workbench::Workbench, mouse::Point)
    pointed = workbench.pointed
    pointed === nothing && return nothing
    chosen = spot_at(workbench, mouse)
    chosen === nothing || draw_preview(pointed.part, chosen.action)
    for spot in action_spots(workbench)
        is_chosen = chosen !== nothing && chosen.action == spot.action
        Raylib.disc(spot.at, SPOT_RADIUS, DARK)
        Raylib.disc(spot.at, SPOT_RADIUS - 2, is_chosen ? GLOW : CARD)
        if spot.action == PUT_BACK
            draw_put_back(spot.at, DARK)
        else
            clockwise = spot.action == TURN_CLOCKWISE
            draw_turn_arrow(spot.at, clockwise, clockwise ? BLUE : ORANGE)
        end
    end
    return nothing
end

# --- Text and buttons ---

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

function draw_tooltip(words::String, mouse::Point)
    isempty(words) && return nothing
    width = Raylib.text_width(words, 20) + 16
    x = clamp(mouse.x + 14, 0, WIDTH - width)
    y = clamp(mouse.y + 22, 0, HEIGHT - 28)
    Raylib.box(x, y, width, 28, DARK)
    Raylib.text(words, x + 8, y + 5, 20, CARD)
    return nothing
end

# --- Screens ---

# Inventory pictures are small versions of the part.
small(ball::Ball, at::Point) = Ball(at.x, at.y, min(ball.radius, 18))
small(ramp::Ramp, at::Point) = Ramp(at.x, at.y, ramp.angle, min(ramp.length, 130))
small(seesaw::Seesaw, at::Point) = Seesaw(at.x, at.y - 12, seesaw.angle, min(seesaw.length, 130))

function draw_panel(game::Game, workbench::Workbench, mouse::Point)
    left = BOARD.x + BOARD.width
    Raylib.box(left, 0, WIDTH - left, HEIGHT, PANEL)
    quest = workbench.quest
    below = draw_wrapped(quest.title, left + 16, 14, 188, 20, DARK)
    if is_solved(workbench)
        draw_wrapped("It works! Well done.", left + 16, below + 10, 188, 20, GREEN)
    else
        Raylib.text("Goal", left + 16, below + 8, 10, FAINT)
        draw_wrapped(quest.goal, left + 16, below + 22, 188, 20, DARK)
    end
    draw_play_button(workbench, mouse)
    draw_reset_button(mouse)
    draw_text_button(QUESTS_BUTTON, "Quests", mouse)
    can_go_on(game) && draw_text_button(NEXT_BUTTON, "Next quest", mouse)
    Raylib.text("Inventory", left + 16, 332, 20, DARK)
    isempty(workbench.inventory) && Raylib.text("empty", left + 16, 360, 20, FAINT)
    for (index, named) in enumerate(workbench.inventory)
        slot = inventory_slot(index)
        draw_button(slot, mouse)
        draw(small(named.part, middle_of(slot)), false)
    end
    return nothing
end

function draw(game::Game, workbench::Workbench, mouse::Point)
    parts = visible_parts(workbench)
    fixed = workbench.quest.fixed
    foreach(draw, parts.floors)
    for basket in parts.baskets
        draw(basket, is_solved(workbench))
    end
    highlighted = workbench.held === nothing ? workbench.pointed : workbench.held
    highlighted === nothing || glow(highlighted.part)
    for (index, ramp) in enumerate(parts.ramps)
        draw(ramp, index <= length(fixed.ramps))
    end
    for (index, seesaw) in enumerate(parts.seesaws)
        draw(seesaw, index <= length(fixed.seesaws))
    end
    for ball in parts.balls
        draw(ball, true)
    end
    draw_spots(workbench, mouse)
    Raylib.box(0, BOARD.height, BOARD.width, HEIGHT - BOARD.height, CARD)
    Raylib.text(hint(workbench), 16, BOARD.height + 11, 20, DARK)
    draw_panel(game, workbench, mouse)
    draw_held(workbench)
    return nothing
end

# A held part stays visible above the panel.
function draw_held(workbench::Workbench)
    held = workbench.held
    held === nothing || draw(held.part, false)
    return nothing
end

function draw_quest_list(game::Game, mouse::Point)
    Raylib.text("Wonderwerk", 60, 30, 40, DARK)
    Raylib.text(game.campaign.title, 60, 82, 20, FAINT)
    for (index, quest) in enumerate(game.campaign.quests)
        card = quest_card(index)
        draw_button(card, mouse)
        Raylib.text(quest.title, card.x + 20, card.y + 14, 20, DARK)
        Raylib.text(quest.goal, card.x + 20, card.y + 42, 20, FAINT)
        if is_done(game, index)
            at = Point(card.x + card.width - 44, card.y + 40)
            Raylib.line(at, at + Point(8, 10), 5.0, GREEN)
            Raylib.line(at + Point(8, 10), at + Point(26, -14), 5.0, GREEN)
        end
    end
    return nothing
end

function draw(game::Game, mouse::Point)
    workbench = game.workbench
    workbench === nothing ? draw_quest_list(game, mouse) : draw(game, workbench, mouse)
    draw_tooltip(tooltip(game, mouse), mouse)
    return nothing
end

is_clickable(game::Game, at::Point) = any(
    area -> contains(area, at), [quest_card(i) for i in eachindex(game.campaign.quests)]
)
is_clickable(workbench::Workbench, at::Point) =
    workbench.held !== nothing ||
    part_at(workbench, at) !== nothing ||
    spot_at(workbench, at) !== nothing ||
    any(area -> contains(area, at), (PLAY_BUTTON, RESET_BUTTON, QUESTS_BUTTON)) ||
    any(index -> contains(inventory_slot(index), at), eachindex(workbench.inventory))

# --- Input and sound ---

function handle_keys!(game::Game, workbench::Workbench)
    is_key(key::Char) = Raylib.is_key_pressed(Int(key))
    Raylib.is_key_pressed(Raylib.SPACE) && play_or_pause!(workbench)
    is_key('R') && stop!(workbench)
    is_key('Q') && act!(workbench, TURN_ANTICLOCKWISE)
    is_key('E') && act!(workbench, TURN_CLOCKWISE)
    is_key('X') && put_back!(workbench)
    is_key('N') && next_quest!(game)
    Raylib.is_key_pressed(Raylib.ESCAPE) && choose_quest!(game)
    return nothing
end

function handle_input!(game::Game)
    at = Raylib.mouse()
    Raylib.is_pressed(Raylib.LEFT) && click!(game, at)
    workbench = game.workbench
    if workbench === nothing
        Raylib.cursor(is_clickable(game, at) ? Raylib.HAND : Raylib.ARROW)
        return nothing
    end
    drag!(workbench, at)
    Raylib.is_released(Raylib.LEFT) && release!(workbench)
    hover!(workbench, at)
    Raylib.cursor(is_clickable(workbench, at) ? Raylib.HAND : Raylib.ARROW)
    handle_keys!(game, workbench)
    return nothing
end

struct Speaker
    knock::Raylib.Sound
    chime::Raylib.Sound
end
Speaker() = Speaker(Raylib.load_sound(wav(KNOCK)), Raylib.load_sound(wav(CHIME)))

function play(speaker::Speaker, sounds::Vector{Sound})
    KNOCK in sounds && Raylib.play(speaker.knock)
    CHIME in sounds && Raylib.play(speaker.chime)
    return nothing
end

is_audible(speaker::Speaker) =
    Raylib.is_playing(speaker.knock) || Raylib.is_playing(speaker.chime)

# A stall slows the game down instead of making it jump.
const LONGEST_FRAME = 0.05

function show_frame!(game::Game, speaker::Speaker, seconds::Float64)
    handle_input!(game)
    advance!(game, seconds)
    workbench = game.workbench
    workbench === nothing || play(speaker, take_sounds!(workbench))
    Raylib.start_frame(PAPER)
    draw(game, Raylib.mouse())
    return nothing
end

"    play_game()\n\nOpen the window and let the player play. Returns whether a window could be opened."
function play_game()
    Raylib.open_window(WIDTH, HEIGHT, "Wonderwerk")
    Raylib.is_window_ready() || return false
    game = Game()
    speaker = Speaker()
    while !Raylib.should_close()
        show_frame!(game, speaker, min(Raylib.frame_seconds(), LONGEST_FRAME))
        Raylib.end_frame()
    end
    Raylib.close_window()
    return true
end
