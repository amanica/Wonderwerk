# The editor shows every part where the file puts it: fixed ones as when playing, movable ones outlined,
# and those in the inventory outlined faintly, each with its name.

draw_edited(part::Union{Ramp,Seesaw}, is_fixed::Bool, view::View, textures::Textures) =
    draw(on_canvas(view, part), is_fixed, textures)
draw_edited(part::Union{Ball,Brick}, ::Bool, view::View, textures::Textures) =
    draw(on_canvas(view, part), true, textures)
draw_edited(part::Union{Basket,Opening}, ::Bool, view::View, ::Textures) = draw(part, view, false)
draw_edited(part::Union{Floor,Spikes,Balloon}, ::Bool, view::View, ::Textures) = draw(part, view)
draw_edited(::Prop, ::Bool, ::View, ::Textures) = nothing

# A picture of a part shrinks to fit its box, with a little room around it.
const PICTURE_MARGIN = 5
# The floor reaches across the world, so its picture shows only a piece.
picture_bounds(part::Part) = bounds(part)
picture_bounds(f::Floor) = (Point(-40, 0), Point(40, f.height))
# With the flags that mark the goal.
picture_bounds(b::Basket) = (Point(b.x - b.width / 2, b.y), Point(b.x + b.width / 2, b.y + b.height + 36))
picture_bounds(o::Opening) = (Point(o.x - o.width / 2, o.y - 44), Point(o.x + o.width / 2, o.y + 8))

"    picture_view(part, box)\n\nA view that shows `part` in the middle of `box` on the screen, no larger than in the level."
function picture_view(part::Part, box::Area)
    lo, hi = picture_bounds(part)
    zoom = min(1.0, (box.width - 2PICTURE_MARGIN) / (hi.x - lo.x), (box.height - 2PICTURE_MARGIN) / (hi.y - lo.y))
    middle = Point((lo.x + hi.x) / 2, (lo.y + hi.y) / 2)
    corner = Point(middle.x - box.width / 2 / zoom, middle.y + box.height / 2 / zoom)
    # With no room for the board, the canvas starts at the top left of the box.
    return View(Point(1, 1), PANEL_WIDTH, HINT_HEIGHT, corner, zoom, false, nothing, 0.0, 0.0)
end

draw_picture(part::Part, view::View, ::Editor, textures::Textures) = draw_edited(part, false, view, textures)
# A picture is small, so its flag is not made larger to be found.
draw_picture(part::Union{Basket,Opening}, view::View, ::Editor, ::Textures) = draw(part, view, false; flag=1.0)
draw_picture(p::Prop, view::View, editor::Editor, textures::Textures) =
    draw(Prop(p.x, p.y, p.width, p.height, owned(editor.adventure, p.picture), true, p.angle), view, textures)
function draw_picture(f::Floor, view::View, ::Editor, ::Textures)
    lo, hi = picture_bounds(f)
    Raylib.line(to_canvas(view, Point(lo.x, hi.y / 2)), to_canvas(view, Point(hi.x, hi.y / 2)), f.height, DARK)
    return nothing
end

function draw_fitted(part::Part, box::Area, editor::Editor, textures::Textures)
    view = picture_view(part, box)
    # A flag grows when zoomed out, so it could reach past the box.
    Raylib.start_clip(box.x, box.y, box.width, box.height)
    start_canvas(view, Point(box.x, box.y))
    draw_picture(part, view, editor, textures)
    end_canvas()
    Raylib.end_clip()
    return nothing
end

role_colour(role::Role) = role == MOVABLE ? OUTLINE : FAINT

function draw_box(view::View, part::Part, color::Raylib.Color, width)
    lo, hi = bounds(part)
    a, b = to_canvas(view, Point(lo.x, hi.y)), to_canvas(view, Point(hi.x, lo.y))
    for (from, to) in ((a, Point(b.x, a.y)), (Point(b.x, a.y), b), (b, Point(a.x, b.y)), (Point(a.x, b.y), a))
        Raylib.line(from, to, width, color)
    end
    return nothing
end

function draw_edited_level(workbench::Workbench, editor::Editor, textures::Textures)
    view = workbench.view
    layout = edited_layout(editor)
    start_canvas(view)
    draw_background(workbench, textures)
    foreach(prop -> draw(prop, view, textures), layout.props)
    for edited in editor.parts
        edited.role == MOVABLE || continue
        part = edited.part
        part isa Union{Ramp,Seesaw,Brick} ? outline(on_canvas(view, part), role_colour(edited.role), 3) :
        draw_box(view, part, role_colour(edited.role), 3.0)
    end
    selected = editor.selected
    selected === nothing || draw_box(view, selected.part, SELECTION, 4.0)
    for edited in editor.parts
        edited.role == IN_INVENTORY || draw_edited(edited.part, edited.role == FIXED, view, textures)
    end
    crown = editor.crown
    if crown !== nothing
        size = crown_size(workbench.puzzle.bonus)
        draw_crown(to_canvas(view, crown), size, CROWN_FAINT, false, 2.0 * size / CROWN_SIZE)
    end
    for edited in editor.parts
        edited.role == MOVABLE || continue
        lo, hi = bounds(edited.part)
        at = to_canvas(view, Point((lo.x + hi.x) / 2, hi.y))
        words = edited.name
        Raylib.text(words, at.x - Raylib.text_width(words, 18) / 2, at.y - 22, 18, DARK)
    end
    end_canvas()
    return nothing
end

const EDITOR_HELP = "Drag anything; off the board removes it. Q/E turn, -/+ size, M movable, X remove, Ctrl+S save, TAB play"

function draw_size_handles(editor::Editor, view::View, mouse::Point)
    for handle in size_handles(editor, view)
        at, is_chosen = handle.at, editor.stretch == handle.kind || distance(handle.at, mouse) <= HANDLE_RADIUS
        Raylib.box(at.x - 7, at.y - 7, 14, 14, DARK)
        Raylib.box(at.x - 5, at.y - 5, 10, 10, is_chosen ? SELECTION : CARD)
    end
    return nothing
end

function draw_edit_spots(editor::Editor, view::View, mouse::Point)
    for spot in edit_spots(editor, view)
        at = spot.at
        Raylib.disc(at, SPOT_RADIUS, DARK)
        Raylib.disc(at, SPOT_RADIUS - 2, distance(at, mouse) <= SPOT_RADIUS ? GLOW : CARD)
        if spot.action == EDIT_PICTURE
            Raylib.box(at.x - 8, at.y - 7, 16, 14, DARK)
            Raylib.box(at.x - 6, at.y - 5, 12, 10, CARD)
            Raylib.line(at + Point(-6, 5), at + Point(-1, -1), 2.0, GREEN)
            Raylib.line(at + Point(-1, -1), at + Point(6, 5), 2.0, GREEN)
        elseif spot.action in (EDIT_ANTICLOCKWISE, EDIT_CLOCKWISE)
            draw_turn_arrow(at, spot.action == EDIT_CLOCKWISE, GREEN)
        elseif spot.action == EDIT_REMOVE
            Raylib.line(at + Point(-6, -6), at + Point(6, 6), 3.0, RED)
            Raylib.line(at + Point(-6, 6), at + Point(6, -6), 3.0, RED)
        else
            Raylib.box(at.x - 7, at.y - 1, 14, 3, DARK)
            spot.action == EDIT_LARGER && Raylib.box(at.x - 1, at.y - 7, 3, 15, DARK)
        end
    end
    return nothing
end

size_words(part::Union{Ramp,Seesaw,Brick}) = string(round(Int, part.length))
size_words(ball::Ball) = string("r", round(Int, ball.radius))

function draw_small_button(area::Area, words::String, mouse::Point)
    draw_button(area, mouse)
    Raylib.text(words, middle_of(area).x - Raylib.text_width(words, 20) / 2, area.y + 1, 20, DARK)
    return nothing
end

"The inventory editor, on top of the board: a row for each kind of part, with how many there are."
function draw_shelf(editor::Editor, mouse::Point, textures::Textures)
    area = shelf_area(editor)
    held = editor.held
    is_target = held !== nothing && held.part isa Movable && editor.is_shelf_open && is_over_shelf(editor, mouse)
    # Blue where it can be dragged, as the minimap's edge.
    is_grabbed = editor.is_holding_shelf || (held === nothing && is_on_shelf_title(editor, mouse))
    draw_card(area, is_target ? GLOW : is_grabbed ? SELECTION : DARK)
    edge = is_grabbed ? 3 : 2
    Raylib.rounded_box(area.x + edge, area.y + edge, area.width - 2edge, area.height - 2edge, CORNER - edge, PANEL)
    Raylib.text("Inventory editor", area.x + 10, area.y + 6, 20, DARK)
    draw_small_button(fold_area(editor), editor.is_shelf_open ? "-" : "+", mouse)
    editor.is_shelf_open || return nothing
    found = groups(editor)
    isempty(found) && Raylib.text("Drop parts here", area.x + 14, area.y + SHELF_TITLE + 22, 20, FAINT)
    for (k, group) in enumerate(found)
        slot = slot_area(editor, k)
        draw_button(slot, mouse, INVENTORY_BOX)
        editor.selected in group && Raylib.rounded_box(slot.x, slot.y, slot.width, 3, 1, SELECTION)
        part = first(group).part
        draw_fitted(part, Area(slot.x + 4, slot.y + 20, slot.width - 76, slot.height - 22), editor, textures)
        words = string(first(group).name, "  ", size_words(part))
        Raylib.text(words, slot.x + 8, slot.y + 4, 16, DARK)
        amount = string("×", length(group))
        Raylib.text(amount, slot.x + slot.width - 62 - Raylib.text_width(amount, 20), slot.y + slot.height - 24, 20, DARK)
        draw_small_button(minus_area(editor, k), "-", mouse)
        draw_small_button(plus_area(editor, k), "+", mouse)
    end
    return nothing
end

"Every picture the selected prop can have, to pick one from."
function draw_picker(editor::Editor, view::View, mouse::Point, textures::Textures)
    editor.is_picking || return nothing
    area = picker_area(view)
    draw_card(area, DARK)
    Raylib.rounded_box(area.x + 2, area.y + 2, area.width - 4, area.height - 4, CORNER - 2, PANEL)
    Raylib.text("Pick a picture", area.x + 12, area.y + 10, 20, DARK)
    close = picker_close(view)
    draw_button(close, mouse, CARD)
    at = middle_of(close)
    Raylib.line(at + Point(-6, -6), at + Point(6, 6), 3.0, DARK)
    Raylib.line(at + Point(-6, 6), at + Point(6, -6), 3.0, DARK)
    bar = picker_scroll_bar(editor, view)
    if bar !== nothing
        Raylib.rounded_box(bar.x, bar.y, bar.width, bar.height, 4, FAINT)
        knob = picker_knob(editor, view, bar)
        Raylib.rounded_box(knob.x, knob.y, knob.width, knob.height, 4, DARK)
    end
    selected = editor.selected
    current = selected !== nothing && selected.part isa Prop ? last(split(selected.part.picture, '/')) : ""
    for (k, name) in enumerate(prop_names(editor.adventure))
        is_cell_shown(view, editor, k) || continue
        cell = picture_cell(view, editor, k)
        draw_button(cell, mouse, INVENTORY_BOX)
        name == current && Raylib.rounded_box(cell.x, cell.y, cell.width, 3, 1, SELECTION)
        texture = get(textures.props, owned(editor.adventure, name), nothing)
        if texture !== nothing
            prop = Prop(0, 0, texture.width, texture.height, name, true)
            draw_fitted(prop, Area(cell.x, cell.y, cell.width, cell.height - 20), editor, textures)
        end
        Raylib.text(name, middle_of(cell).x - Raylib.text_width(name, 18) / 2, cell.y + cell.height - 21, 18, DARK)
    end
    return nothing
end

role_words(::Nothing) = "Select a part"
role_words(edited::EditedPart) =
    edited.role == FIXED ? "Fixed" : edited.role == MOVABLE ? "Movable" : "In the inventory"

function draw_editor(game::Game, workbench::Workbench, editor::Editor, mouse::Point, textures::Textures)
    draw_edited_level(workbench, editor, textures)
    draw_scroll_bars(workbench, mouse)
    draw_map_panel(workbench, mouse, edited_layout(editor))
    draw_shelf(editor, mouse, textures)
    view = workbench.view
    draw_size_handles(editor, view, mouse)
    draw_edit_spots(editor, view, mouse)
    draw_picker(editor, view, mouse, textures)
    draw_bottom_line(EDITOR_HELP, board(view).width, view.height)
    area = panel(view)
    draw_shade(Point(area.x, area.y), Point(-1, 0), area.height)
    Raylib.box(area.x, area.y, area.width, area.height, PANEL)
    left = USUAL_WIDTH - PANEL_WIDTH
    Raylib.start_shift(Point(area.x - left, 0))
    at = to_panel(view, mouse)
    draw_close_button(at, CARD)
    draw_help_button(at)
    below = draw_wrapped(workbench.puzzle.title, left + 16, 14, 116, 20, DARK)
    Raylib.text("Editing the draft", left + 16, below + 10, 20, GREEN)
    is_saved = !has_unsaved_edits(editor)
    Raylib.text(is_saved ? "Saved" : "Not saved yet", left + 16, below + 34, 20, is_saved ? FAINT : RED)
    draw_text_button(EDITOR_PLAY_BUTTON, "Play", at)
    draw_text_button(SAVE_BUTTON, "Save", at)
    draw_text_button(EDITOR_RESET_BUTTON, "Reset", at)
    draw_text_button(ROLE_BUTTON, role_words(editor.selected), at)
    Raylib.text("Drag in parts", left + 16, 314, 20, DARK)
    foreach(k -> draw_button(add_button(k), at, INVENTORY_BOX), eachindex(ADDED_KINDS))
    Raylib.end_shift()
    # A picture sets its own shift, so it is placed where the panel is now.
    for (k, kind) in enumerate(ADDED_KINDS)
        box = add_button(k)
        shifted = Area(box.x + area.x - left, box.y, box.width, box.height)
        draw_fitted(new_part(editor, kind, Point(0, 0)), shifted, editor, textures)
    end
    return nothing
end
