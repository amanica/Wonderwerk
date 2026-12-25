# The inventory shows each kind of part once, one below the other. When they do not fit, the panel scrolls.

"""
All parts of one kind in the inventory. `part` is the one put away last, which comes out first: taking
it back then undoes putting it away. `area` is on the screen.
"""
struct InventoryBox
    part::Movable
    # Where `part` is in the inventory.
    index::Int
    count::Int
    area::Area
end

const BOX_SPACE = 68.0

# The order of the boxes. Bricks of each length have their own, right after the whole ones; wedges come last.
kind_number(ramp::Ramp) = is_hard(ramp.material) ? 5.0 : 1.0
kind_number(::Seesaw) = 2.0
kind_number(::Ball) = 3.0
kind_number(brick::Brick) = (brick.is_wedge ? 7.0 : 5.0) - brick.length / BRICK_WIDTH

kinds_in(inventory::Vector{Named}) =
    sort!(unique(Float64[kind_number(named.part) for named in inventory]))

# Below the lowest thing in the panel.
const PANEL_MARGIN = 16.0
# Pixels for each notch of the wheel.
const PANEL_WHEEL_STEP = 40.0

"How far down the things in the panel reach when it is not scrolled."
function panel_length(workbench::Workbench)
    push = workbench.view.panel_push
    has_control(workbench, INVENTORY) || return NEXT_BUTTON.y + NEXT_BUTTON.height + PANEL_MARGIN + push
    last_slot = inventory_slot(max(1, length(kinds_in(workbench.inventory))))
    return last_slot.y + last_slot.height + PANEL_MARGIN + push
end

most_panel_scroll(workbench::Workbench) = max(0.0, panel_length(workbench) - workbench.view.height)
"How far the panel is scrolled down: never past its end, so not at all when it fits."
panel_scroll(workbench::Workbench) = clamp(workbench.view.panel_scroll, 0.0, most_panel_scroll(workbench))

"    scroll_panel!(workbench, by)\n\nScroll the panel down by this many pixels, or up when negative."
function scroll_panel!(workbench::Workbench, by::Real)
    workbench.view.panel_scroll = clamp(panel_scroll(workbench) + by, 0.0, most_panel_scroll(workbench))
    return nothing
end

"Where a place on the screen is among the panel's buttons as they are laid out for a window of the usual size."
to_panel(workbench::Workbench, p::Point) =
    to_panel(workbench.view, p) + Point(0, panel_scroll(workbench) - workbench.view.panel_push)
"Where a place among the panel's buttons, as laid out for a window of the usual size, is on the screen."
from_panel(workbench::Workbench, p::Point) = p + Point(
    panel(workbench.view).x - (USUAL_WIDTH - PANEL_WIDTH), workbench.view.panel_push - panel_scroll(workbench)
)
"Where a place on the screen is among the words at the top of the panel, which nothing pushes down."
to_panel_top(workbench::Workbench, p::Point) = to_panel(workbench, p) + Point(0, workbench.view.panel_push)

is_on_close(workbench::Workbench, at::Point) = contains(CLOSE_BUTTON, to_panel_top(workbench, at))

"    inventory_boxes(workbench)\n\nA box for each kind of part, where it is on the screen."
function inventory_boxes(workbench::Workbench)
    inventory = workbench.inventory
    boxes = InventoryBox[]
    has_control(workbench, INVENTORY) || return boxes
    for kind in kinds_in(inventory)
        index = something(findlast(named -> kind_number(named.part) == kind, inventory), 1)
        amount = count(named -> kind_number(named.part) == kind, inventory)
        slot = inventory_slot(length(boxes) + 1)
        corner = from_panel(workbench, Point(slot.x, slot.y))
        place = Area(corner.x, corner.y, slot.width, slot.height)
        push!(boxes, InventoryBox(inventory[index].part, index, amount, place))
    end
    return boxes
end

"The inventory boxes; those scrolled out of the window too."
shown_boxes(workbench::Workbench) = inventory_boxes(workbench)

function box_at(workbench::Workbench, at::Point)
    for box in shown_boxes(workbench)
        contains(box.area, at) && return box
    end
    return nothing
end
