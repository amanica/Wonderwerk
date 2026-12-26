# Inventory pictures look the same for every part of a kind.
picture(::Ball, at::Point) = Ball(at.x, at.y, 18)
picture(brick::Brick, at::Point) = Brick(at.x, at.y, 0, brick.length, brick.is_wedge)
picture(ramp::Ramp, at::Point) = Ramp(at.x, at.y, 0, 126, ramp.material)
picture(::Seesaw, at::Point) = Seesaw(at.x, at.y - 12, 0, 126)

function draw_inventory(workbench::Workbench, mouse::Point, textures::Textures)
    for box in shown_boxes(workbench)
        area = box.area
        draw_button(area, mouse, INVENTORY_BOX)
        draw(picture(box.part, middle_of(area) + Point(-20, 0)), false, textures)
        amount = string("×", box.count)
        right = area.x + area.width - 8
        Raylib.text(amount, right - Raylib.text_width(amount, 20), area.y + 21, 20, DARK)
    end
    return nothing
end

# A thin bar along the right of the panel, when it scrolls, showing which part of it is in sight.
function draw_panel_bar(workbench::Workbench)
    most = most_panel_scroll(workbench)
    most > 0 || return nothing
    area, length = panel(workbench.view), panel_length(workbench)
    top = area.height * panel_scroll(workbench) / length
    Raylib.rounded_box(area.x + area.width - 9, top + 4, 6, area.height * area.height / length - 8, 3, FAINT)
    return nothing
end

# How far down the words at the top of the panel reach, before or after the puzzle is solved.
function words_bottom(puzzle::Puzzle, below_title::Real)
    goal = below_title + 34 + wrapped_height(puzzle.goal, 188, 20)
    bonus = puzzle.bonus === nothing ? "And the bonus!" : "Bonus: $(bonus_goal(puzzle.bonus))"
    solved = below_title + 10 + wrapped_height("It works! Well done.", 188, 20) + wrapped_height(bonus, 188, 20)
    return max(goal, solved)
end

function draw_panel(game::Game, workbench::Workbench, mouse::Point, textures::Textures)
    area = panel(workbench.view)
    draw_shade(Point(area.x, area.y), Point(-1, 0), area.height)
    Raylib.box(area.x, area.y, area.width, area.height, PANEL)
    left = USUAL_WIDTH - PANEL_WIDTH
    Raylib.start_shift(Point(area.x - left, -panel_scroll(workbench)))
    puzzle = workbench.puzzle
    draw_close_button(to_panel_top(workbench, mouse), is_close_highlighted(game) ? pulsing_green(game) : CARD)
    draw_help_button(to_panel_top(workbench, mouse))
    draw_saves_button(to_panel_top(workbench, mouse), is_lit_flash(game.just_loaded))
    draw_save_now_button(to_panel_top(workbench, mouse), is_lit_flash(game.just_saved))
    below = draw_wrapped(puzzle.title, left + 16, 48, 188, 20, DARK)
    # The same for both, so that the buttons do not jump when the puzzle is solved.
    workbench.view.panel_push = max(0.0, words_bottom(puzzle, below) + 6 - PLAY_BUTTON.y)
    if is_solved(workbench)
        below = draw_wrapped("It works! Well done.", left + 16, below + 10, 188, 20, GREEN)
        bonus = puzzle.bonus
        if has_earned_bonus(workbench)
            draw_wrapped("And the bonus!", left + 16, below, 188, 20, GREEN)
        elseif bonus !== nothing
            draw_wrapped("Bonus: $(bonus_goal(bonus))", left + 16, below, 188, 20, FAINT)
        end
    else
        Raylib.text("Goal", left + 16, below + 10, 20, FAINT)
        draw_wrapped(puzzle.goal, left + 16, below + 34, 188, 20, DARK)
    end
    Raylib.end_shift()
    Raylib.start_shift(Point(area.x - left, workbench.view.panel_push - panel_scroll(workbench)))
    mouse = to_panel(workbench, mouse)
    draw_play_button(workbench, mouse)
    draw_reset_button(mouse)
    has_control(workbench, SPEEDING) && draw_speed_slider(workbench)
    draw_text_button(START_OVER_BUTTON, "Restart", mouse)
    can_edit(game) && draw_text_button(EDIT_BUTTON, "Edit", mouse)
    can_go_on(game) && draw_text_button(NEXT_BUTTON, "Next", mouse, is_next_highlighted(game) ? pulsing_green(game) : CARD)
    has_inventory = has_control(workbench, INVENTORY)
    has_inventory && Raylib.text("Inventory", left + 16, 338, 20, DARK)
    has_inventory && isempty(workbench.inventory) && Raylib.text("empty", left + 16, 366, 20, FAINT)
    lit = inventory_crown(workbench)
    if has_inventory && lit !== nothing
        draw_crown(middle_of(INVENTORY_CROWN), CROWN_SIZE, lit ? GLOW : CROWN_FAINT, lit)
    end
    Raylib.end_shift()
    draw_panel_bar(workbench)
    return nothing
end

# Parts cannot be left outside the world, so its edge shows while one is held.
function draw_edge(view::View)
    low, high = to_canvas(view, Point(0, 0)), to_canvas(view, view.world)
    corners = (low, Point(low.x, high.y), high, Point(high.x, low.y))
    for k in 1:4
        Raylib.line(corners[k], corners[mod1(k + 1, 4)], 2.0, EDGE)
    end
    return nothing
end

draw_bar(::Nothing, ::Bool) = nothing
draw_bar(bar::Area, is_pointed::Bool) =
    Raylib.rounded_box(bar.x, bar.y, bar.width, bar.height, bar.width / 2, is_pointed ? SELECTION : FAINT)

function draw_scroll_bars(workbench::Workbench, mouse::Point)
    used = workbench.tool == NO_TOOL ? tool_at(workbench, mouse) : workbench.tool
    draw_bar(up_bar(workbench.view), used == UP_BAR)
    draw_bar(across_bar(workbench.view), used == ACROSS_BAR)
    return nothing
end

function draw(game::Game, workbench::Workbench, mouse::Point, textures::Textures)
    # The packaged game has no puzzle files to edit, so it is built without the editor.
    editor = game.editor
    IS_TRIMMED || editor === nothing || return draw_editor(game, workbench, editor, mouse, textures)
    preview = game.is_choosing_save ? game.save_preview : nothing
    draw_level(something(preview, workbench), textures)
    view = workbench.view
    draw_spots(workbench, mouse)
    draw_scroll_bars(workbench, mouse)
    draw_map_panel(workbench, mouse)
    draw_broken_count(workbench)
    area = board(view)
    draw_bottom_line(hint(workbench), area.width, view.height)
    draw_panel(game, workbench, mouse, textures)
    has_control(workbench, INVENTORY) && draw_inventory(workbench, mouse, textures)
    draw_held(workbench, textures)
    game.is_choosing_save && draw_saves(game, mouse)
    return nothing
end

"    draw_level(workbench, textures, at)\n\nDraw the parts on the board, with its top left at `at` on the screen."
function draw_level(workbench::Workbench, textures::Textures, at::Point=Point(0, 0))
    parts = visible_parts(workbench)
    fixed = workbench.puzzle.fixed
    view = workbench.view
    start_canvas(view, at)
    draw_background(workbench, textures)
    foreach(prop -> draw(prop, view, textures), parts.props)
    workbench.held === nothing || draw_edge(view)
    foreach(floor -> draw(floor, view), parts.floors)
    for basket in parts.baskets
        draw(basket, view, is_solved(workbench))
    end
    foreach(opening -> draw(opening, view, is_solved(workbench)), parts.openings)
    foreach(spikes -> draw(spikes, view), parts.spikes)
    draw_shadows(workbench, parts, SHADOW_OFFSET)
    shown(named) = on_canvas(view, shown_part(workbench, named))
    if !can_pause(workbench)
        for named in workbench.placed
            is_broken(workbench, named) || outline(shown(named), OUTLINE, 3)
        end
    end
    highlighted = workbench.held === nothing ? workbench.pointed : workbench.held
    is_in_the_way = workbench.held !== nothing && overlaps(workbench)
    highlighted === nothing || outline(shown(highlighted), is_in_the_way ? RED : SELECTION, 5)
    draw_bonus_crown(workbench)
    for (index, ramp) in enumerate(parts.ramps)
        draw(on_canvas(view, ramp), index <= length(fixed.ramps), textures)
    end
    for (index, seesaw) in enumerate(parts.seesaws)
        draw(on_canvas(view, seesaw), index <= length(fixed.seesaws), textures)
    end
    for brick in parts.bricks
        draw(on_canvas(view, brick), false, textures)
    end
    foreach(piece -> draw(piece, view), rubble(workbench))
    for ball in parts.balls
        draw(on_canvas(view, ball), true, textures)
    end
    foreach(balloon -> draw(balloon, view), parts.balloons)
    end_canvas()
    return nothing
end

# Over the whole world, cut to its shape rather than stretched, and faint so that the parts stand out.
function draw_background(workbench::Workbench, textures::Textures)
    texture = get(textures.backgrounds, workbench.puzzle.background, nothing)
    texture === nothing && return nothing
    world = workbench.puzzle.world
    scale = max(world.x / texture.width, world.y / texture.height)
    shown = (1 / scale) * world
    from = Raylib.Rectangle((texture.width - shown.x) / 2, texture.height - shown.y, shown.x, shown.y)
    top_left = to_canvas(workbench.view, Point(0, world.y))
    to = Raylib.Rectangle(top_left.x, top_left.y, world.x, world.y)
    Raylib.picture(texture, from, to, BACKGROUND_TINT)
    return nothing
end

# Faint unless it is solid, so that the player can tell what is in the way.
function draw(prop::Prop, view::View, textures::Textures)
    texture = get(textures.props, prop.picture, nothing)
    texture === nothing && return nothing
    top_left = to_canvas(view, Point(prop.x - prop.width / 2, prop.y + prop.height))
    whole = Raylib.Rectangle(0, 0, texture.width, texture.height)
    to = Raylib.Rectangle(top_left.x, top_left.y, prop.width, prop.height)
    tint = prop.is_solid ? Raylib.UNTINTED : PROP_TINT
    # The screen's y runs down, so an anticlockwise angle turns the picture the other way there.
    prop.angle == 0 ? Raylib.picture(texture, whole, to, tint) : Raylib.turned_picture(texture, whole, to, tint, -rad2deg(prop.angle))
    return nothing
end

function draw_bonus_crown(workbench::Workbench)
    crown = bonus_crown(workbench.puzzle.bonus)
    crown === nothing && return nothing
    machine = workbench.machine
    touched = machine !== nothing && machine.has_touched_crown
    size = crown_size(workbench.puzzle.bonus)
    width = 2.0 * size / CROWN_SIZE
    draw_crown(to_canvas(workbench.view, crown), size, touched ? GLOW : CROWN_FAINT, touched, width)
    return nothing
end

function draw_broken_count(workbench::Workbench)
    broken = broken_count(workbench)
    broken === nothing && return nothing
    Raylib.text("Broken: $broken", Int(BROKEN_COUNT.x), Int(BROKEN_COUNT.y) + 2, 20, DARK)
    lit = broken_crown(workbench)
    lit === nothing && return nothing
    draw_crown(middle_of(BROKEN_CROWN), CROWN_SIZE, lit ? GLOW : CROWN_FAINT, lit)
    return nothing
end

# A held part is lifted off the board, so its shadow falls further.
const HELD_SHADOW_OFFSET = 3 * SHADOW_OFFSET

# Under all parts, so that a shadow falls only on the board.
function draw_shadows(workbench::Workbench, parts::Layout, offset::Point)
    view = workbench.view
    for basket in parts.baskets
        for (from, to) in sides(basket)
            Raylib.line(to_canvas(view, from) + offset, to_canvas(view, to) + offset, THICKNESS, SHADOW)
        end
    end
    foreach(part -> draw_shadow(on_canvas(view, part), offset), parts.ramps)
    foreach(part -> draw_shadow(on_canvas(view, part), offset), parts.seesaws)
    foreach(part -> draw_shadow(on_canvas(view, part), offset), parts.bricks)
    foreach(part -> draw_shadow(on_canvas(view, part), offset), parts.balls)
    foreach(balloon -> draw_shadow(balloon, view, offset), parts.balloons)
    return nothing
end

# A held part stays visible above the panel.
function draw_held(workbench::Workbench, textures::Textures)
    held = workbench.held
    held === nothing && return nothing
    start_canvas(workbench.view)
    draw_shadow(on_canvas(workbench.view, held.part), HELD_SHADOW_OFFSET)
    draw(on_canvas(workbench.view, held.part), false, textures)
    end_canvas()
    return nothing
end

function draw_padlock(at::Point)
    Raylib.line(at + Point(-8, 0), at + Point(-8, -14), 4.0, FAINT)
    Raylib.line(at + Point(8, 0), at + Point(8, -14), 4.0, FAINT)
    Raylib.line(at + Point(-10, -14), at + Point(10, -14), 4.0, FAINT)
    Raylib.box(at.x - 13, at.y - 4, 26, 20, FAINT)
    Raylib.disc(at + Point(0, 6), 3.0, PANEL)
    return nothing
end

# A shadow that fades away from an edge starting at `from`, `length` long, towards `away`.
function draw_shade(from::Point, away::Point, length)
    for k in 1:SHADE_STEPS
        at = from + k * away
        Raylib.box(at.x, at.y, away.x == 0 ? length : 1, away.x == 0 ? 1 : length, Raylib.Color(70, 50, 25, 40 - 5k))
    end
    return nothing
end
const SHADE_STEPS = 7

function draw_bottom_line(words::String, width, window_height)
    top = window_height - HINT_HEIGHT
    draw_shade(Point(0, top), Point(0, -1), width)
    Raylib.box(0, top, width, HINT_HEIGHT, CARD)
    Raylib.text(words, 16, top + 11, 20, DARK)
    return nothing
end

"    needle_angle(percent)\n\nWhere the needle of the difficulty dial points: left for easy, up halfway, right for hard."
needle_angle(percent::Real) = pi * (1 - clamp(percent, 0, 100) / 100)

blend(a::Raylib.Color, b::Raylib.Color, t::Real) = Raylib.Color(
    round(UInt8, a.red + (Int(b.red) - a.red) * t),
    round(UInt8, a.green + (Int(b.green) - a.green) * t),
    round(UInt8, a.blue + (Int(b.blue) - a.blue) * t),
    0xff,
)

const DIAL_STEPS = 16

# A rev counter on the line of the title, which is short: green on the left, red on the right.
function draw_difficulty(card::Area, percent::Real)
    # The dial is a half circle, so its hub sits below the middle.
    hub = icon_spot(card, 1) + Point(0, 5)
    radius = 13.0
    on_dial(angle, length) = hub + length * Point(cos(angle), -sin(angle))
    for step in 1:DIAL_STEPS
        from, to = pi * (1 - (step - 1) / DIAL_STEPS), pi * (1 - step / DIAL_STEPS)
        along = (step - 0.5) / DIAL_STEPS
        color = along < 0.5 ? blend(GREEN, GLOW, 2 * along) : blend(GLOW, RED, 2 * along - 1)
        Raylib.line(on_dial(from, radius), on_dial(to, radius), 4.0, color)
    end
    Raylib.line(hub, on_dial(needle_angle(percent), radius - 1), 2.5, DARK)
    Raylib.disc(hub, 3.0, DARK)
    return nothing
end

# Beside the name of the game; once every puzzle is solved it is green with a tick, and a crown joins it
# once every bonus goal is met too.
function draw_adventure_title(game::Game)
    solved = is_adventure_solved(game)
    left = 80 + Raylib.text_width("Wonderwerk", 40)
    title = game.adventure.title
    Raylib.text(title, left, 46, 20, solved ? GREEN : FAINT)
    solved || return nothing
    at = Point(left + Raylib.text_width(title, 20) + 14, 58)
    Raylib.line(at, at + Point(8, 10), 5.0, GREEN)
    Raylib.line(at + Point(8, 10), at + Point(26, -14), 5.0, GREEN)
    is_adventure_crowned(game) && draw_crown(at + Point(50, -2), CROWN_SIZE, GLOW, true)
    return nothing
end

# The level beside the list, as it plays by itself, under its title and goal.
function draw_preview(game::Game, textures::Textures)
    area, picture, workbench = preview_area(game), preview_picture(game), game.preview.workbench
    (area === nothing || picture === nothing || workbench === nothing) && return nothing
    draw_card(area, CARD)
    index, puzzle = game.preview.index, previewed_puzzle(game)
    is_open = is_unlocked(game, index)
    inset = PREVIEW_MARGIN / 2
    Raylib.text(puzzle.title, area.x + inset, area.y + inset, 30, is_open ? DARK : FAINT)
    is_open || draw_padlock(Point(area.x + inset + Raylib.text_width(puzzle.title, 30) + 30, area.y + inset + 22))
    for (k, line) in enumerate(first(wrapped(puzzle.goal, area.width - 2 * inset, 20), 3))
        Raylib.text(line, area.x + inset, area.y + inset + 40 + 24 * (k - 1), 20, FAINT)
    end
    Raylib.box(picture.x, picture.y, picture.width, picture.height, PAPER)
    Raylib.start_clip(picture.x, picture.y, picture.width, picture.height)
    draw_level(workbench, textures, Point(picture.x, picture.y))
    # Greyed out and marked, so that it is not taken for a puzzle to play here.
    Raylib.box(picture.x, picture.y, picture.width, picture.height, PREVIEW_HAZE)
    size = round(Int, clamp(picture.width / 6, 40, 160))
    mark = "PREVIEW"
    at = middle_of(picture) - 0.5 * Point(Raylib.text_width(mark, size), size)
    Raylib.text(mark, at.x, at.y, size, PREVIEW_MARK)
    layout = game.preview.layout
    if layout > 0
        saved = game.preview.layouts[layout]
        words = string(saved.is_solved ? "Your solution" : "Your layout", ", saved ", saved.when)
        Raylib.text(words, picture.x + 12, picture.y + 12, 20, DARK)
    end
    Raylib.end_clip()
    return nothing
end

function draw_puzzle_list(game::Game, mouse::Point, textures::Textures)
    draw_preview(game, textures)
    for (index, puzzle) in enumerate(game.adventure.puzzles)
        card = puzzle_card(game, index)
        is_open = is_unlocked(game, index)
        if is_open
            draw_puzzle_card(card, mouse)
        else
            draw_card(card, PANEL; has_shadow=false)
            draw_padlock(icon_spot(card, 3))
        end
        # Only the title: the preview beside the list shows the goal, which is often too long for a card.
        Raylib.text(puzzle.title, card.x + 20, card.y + (card.height - 20) / 2, 20, is_open ? DARK : FAINT)
        bonus = puzzle.bonus
        if is_open && bonus !== nothing
            crowns = crown_area(card)
            draw_crown(middle_of(crowns), CROWN_SIZE, has_crown(game, index) ? GLOW : CROWN_FAINT, has_crown(game, index))
        end
        # A draft may have no solutions yet, which the dial needs.
        puzzle.is_draft && Raylib.text("draft", icon_spot(card, 1).x - 80, card.y + 12, 20, ORANGE)
        !puzzle.is_draft && shows_difficulty(game, index) && draw_difficulty(card, difficulty(puzzle))
        if is_done(game, index)
            # The tick is 26 wide and 24 high.
            at = icon_spot(card, 3) + Point(-13, 2)
            Raylib.line(at, at + Point(8, 10), 5.0, GREEN)
            Raylib.line(at + Point(8, 10), at + Point(26, -14), 5.0, GREEN)
        end
    end
    bar = list_bar(game)
    bar === nothing || draw_bar(bar, game.list_grab !== nothing || contains(bar, mouse))
    # Over the cards that are scrolled away under them.
    Raylib.box(0, 0, game.window.x, puzzle_card(1).y - 2, PAPER)
    Raylib.text("Wonderwerk", 60, 30, 40, DARK)
    draw_adventure_title(game)
    draw_text_button(help_button(game), "Help", mouse)
    draw_player_button(game, game.is_choosing_player ? Point(-1, -1) : mouse)
    draw_bottom_line(hint(game), game.window.x, game.window.y)
    is_newer = has_newer_version()
    version = is_newer ? update_text() : version_text()
    width = Raylib.text_width(version, 20)
    Raylib.text(version, game.window.x - width - 16, game.window.y - HINT_HEIGHT + 11, 20, is_newer ? GREEN : FAINT)
    return nothing
end

function draw(game::Game, mouse::Point, textures::Textures, tip::String=tooltip(game, mouse))
    workbench = game.workbench
    workbench === nothing ? draw_puzzle_list(game, mouse, textures) : draw(game, workbench, mouse, textures)
    draw_confetti(game)
    size = crown_burst(game)
    size > 0 && draw_crown(0.5 * game.window, size, GLOW, false, clamp(size / 30, 4.0, 16.0))
    workbench === nothing && game.is_choosing_player && draw_players(game, mouse)
    game.is_helping && draw_help(game)
    draw_tooltip(tip, mouse, game.window)
    return nothing
end
