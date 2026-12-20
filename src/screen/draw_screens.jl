# Inventory pictures look the same for every part of a kind.
picture(::Ball, at::Point) = Ball(at.x, at.y, 18)
picture(::Ramp, at::Point) = Ramp(at.x, at.y, 0, 126)
picture(::Seesaw, at::Point) = Seesaw(at.x, at.y - 12, 0, 126)

function draw_inventory(workbench::Workbench, mouse::Point, textures::Textures)
    for box in shown_boxes(workbench)
        area = box.area
        draw_button(area, mouse)
        draw(picture(box.part, middle_of(area) + Point(-20, 0)), false, textures)
        amount = string("×", box.count)
        right = area.x + area.width - 8
        Raylib.text(amount, right - Raylib.text_width(amount, 20), area.y + 21, 20, DARK)
    end
    hidden = most_skipped(workbench)
    if hidden > 0
        area, fitting = inventory_area(workbench.view), boxes_that_fit(workbench.view)
        step = area.height / (hidden + fitting)
        top = area.y + step * skipped_boxes(workbench)
        Raylib.box(area.x + area.width + 5, top, 6, step * fitting, FAINT)
    end
    return nothing
end

function draw_panel(game::Game, workbench::Workbench, mouse::Point, textures::Textures)
    area = panel(workbench.view)
    Raylib.box(area.x, area.y, area.width, area.height, PANEL)
    left = USUAL_WIDTH - PANEL_WIDTH
    Raylib.start_shift(Point(area.x - left, 0))
    mouse = to_panel(workbench.view, mouse)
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
    draw_text_button(START_OVER_BUTTON, "Restart", mouse)
    can_go_on(game) && draw_text_button(NEXT_BUTTON, "Next", mouse, next_button_color(game))
    has_inventory = has_control(workbench, INVENTORY)
    has_inventory && Raylib.text("Inventory", left + 16, 338, 20, DARK)
    has_inventory && isempty(workbench.inventory) && Raylib.text("empty", left + 16, 366, 20, FAINT)
    Raylib.end_shift()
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

# Thin bars that show which part of a large world is visible.
function draw_scroll_bars(view::View)
    area, free = board(view), room(view)
    size = view.zoom * view.world
    if can_scroll_across(view)
        left = view.corner.x / view.world.x * free.x
        Raylib.box(left, area.height - 9, free.x^2 / size.x, 6, FAINT)
    end
    if can_scroll_up(view)
        length = free.y^2 / size.y
        top = free.y - (view.corner.y - lowest(view)) / view.world.y * free.y - length
        Raylib.box(area.width - 9, top, 6, length, FAINT)
    end
    return nothing
end

function draw(game::Game, workbench::Workbench, mouse::Point, textures::Textures)
    parts = visible_parts(workbench)
    fixed = workbench.quest.fixed
    view = workbench.view
    start_canvas(view)
    workbench.held === nothing || draw_edge(view)
    foreach(floor -> draw(floor, view), parts.floors)
    for basket in parts.baskets
        draw(basket, view, is_solved(workbench))
    end
    shown(named) = on_canvas(view, shown_part(workbench, named))
    if !can_pause(workbench)
        foreach(named -> outline(shown(named), OUTLINE, 3), workbench.placed)
    end
    highlighted = workbench.held === nothing ? workbench.pointed : workbench.held
    highlighted === nothing || outline(shown(highlighted), GLOW, 5)
    for (index, ramp) in enumerate(parts.ramps)
        draw(on_canvas(view, ramp), index <= length(fixed.ramps), textures)
    end
    for (index, seesaw) in enumerate(parts.seesaws)
        draw(on_canvas(view, seesaw), index <= length(fixed.seesaws), textures)
    end
    for ball in parts.balls
        draw(on_canvas(view, ball), true, textures)
    end
    end_canvas()
    draw_spots(workbench, mouse)
    draw_scroll_bars(view)
    area = board(view)
    Raylib.box(0, area.height, area.width, HINT_HEIGHT, CARD)
    Raylib.text(hint(workbench), 16, area.height + 11, 20, DARK)
    draw_panel(game, workbench, mouse, textures)
    has_control(workbench, INVENTORY) && draw_inventory(workbench, mouse, textures)
    has_control(workbench, ZOOMING) && draw_zoom_buttons(view, mouse)
    draw_held(workbench, textures)
    return nothing
end

# A held part stays visible above the panel.
function draw_held(workbench::Workbench, textures::Textures)
    held = workbench.held
    held === nothing && return nothing
    start_canvas(workbench.view)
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

function draw_quest_list(game::Game, mouse::Point)
    Raylib.text("Wonderwerk", 60, 30, 40, DARK)
    Raylib.text(game.campaign.title, 60, 82, 20, FAINT)
    for (index, quest) in enumerate(game.campaign.quests)
        card = quest_card(index)
        is_open = is_unlocked(game, index)
        if is_open
            draw_button(card, mouse)
        else
            Raylib.box(card.x, card.y, card.width, card.height, PANEL)
            draw_padlock(Point(card.x + card.width - 32, card.y + 42))
        end
        Raylib.text(quest.title, card.x + 20, card.y + 14, 20, is_open ? DARK : FAINT)
        Raylib.text(quest.goal, card.x + 20, card.y + 42, 20, FAINT)
        if is_done(game, index)
            at = Point(card.x + card.width - 44, card.y + 40)
            Raylib.line(at, at + Point(8, 10), 5.0, GREEN)
            Raylib.line(at + Point(8, 10), at + Point(26, -14), 5.0, GREEN)
        end
    end
    return nothing
end

function draw(game::Game, mouse::Point, textures::Textures)
    workbench = game.workbench
    workbench === nothing ? draw_quest_list(game, mouse) : draw(game, workbench, mouse, textures)
    draw_confetti(game)
    draw_tooltip(tooltip(game, mouse), mouse, game.window)
    return nothing
end
