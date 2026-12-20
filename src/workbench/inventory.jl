# The inventory shows each kind of part once. Boxes that do not fit above the zoom buttons scroll.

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

# The order of the boxes. Bricks of each length have their own, right after the whole ones.
kind_number(ramp::Ramp) = is_hard(ramp.material) ? 5.0 : 1.0
kind_number(::Seesaw) = 2.0
kind_number(::Ball) = 3.0
kind_number(brick::Brick) = 5.0 - brick.length / BRICK_WIDTH

"Where the inventory is on the screen. It always ends above the zoom buttons."
function inventory_area(view::View)
    first_slot = inventory_slot(1)
    bottom = zoom_button(view, ZOOM_IN).y - 8
    return Area(panel(view).x + 16, first_slot.y, first_slot.width, bottom - first_slot.y)
end

boxes_that_fit(view::View) =
    max(1, floor(Int, (inventory_area(view).height + BOX_SPACE - inventory_slot(1).height) / BOX_SPACE))

kinds_in(inventory::Vector{Named}) =
    sort!(unique(Float64[kind_number(named.part) for named in inventory]))

most_skipped(workbench::Workbench) =
    max(0, length(kinds_in(workbench.inventory)) - boxes_that_fit(workbench.view))

# Fewer than were scrolled away when the window grew or a box is gone.
skipped_boxes(workbench::Workbench) = min(workbench.skipped_boxes, most_skipped(workbench))

"    inventory_boxes(workbench)\n\nA box for each kind of part, also those that are scrolled out of sight."
function inventory_boxes(workbench::Workbench)
    inventory = workbench.inventory
    area = inventory_area(workbench.view)
    boxes = InventoryBox[]
    has_control(workbench, INVENTORY) || return boxes
    for kind in kinds_in(inventory)
        index = something(findlast(named -> kind_number(named.part) == kind, inventory), 1)
        amount = count(named -> kind_number(named.part) == kind, inventory)
        y = area.y + BOX_SPACE * (length(boxes) - skipped_boxes(workbench))
        place = Area(area.x, y, area.width, inventory_slot(1).height)
        push!(boxes, InventoryBox(inventory[index].part, index, amount, place))
    end
    return boxes
end

function shown_boxes(workbench::Workbench)
    boxes = inventory_boxes(workbench)
    first_shown = skipped_boxes(workbench) + 1
    last_shown = min(length(boxes), skipped_boxes(workbench) + boxes_that_fit(workbench.view))
    return boxes[first_shown:last_shown]
end

"    scroll_inventory!(workbench, by)\n\nMove on by this many boxes, as far as there are any."
function scroll_inventory!(workbench::Workbench, by::Int)
    workbench.skipped_boxes = clamp(skipped_boxes(workbench) + by, 0, most_skipped(workbench))
    return nothing
end

function box_at(workbench::Workbench, at::Point)
    for box in shown_boxes(workbench)
        contains(box.area, at) && return box
    end
    return nothing
end
