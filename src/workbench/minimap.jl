# A panel on top of the board with the zoom buttons, and above them the whole level in small when it does
# not fit on the board. Its border moves it.

const LEAST_MAP_HEIGHT = 180.0
const MOST_MAP_HEIGHT = 260.0
const MAP_BORDER = 8.0
# Between the map and the edge of the board, with room for the scroll bars.
const MAP_MARGIN = 24.0

const ZOOM_BUTTON = Point(38, 26)
const ZOOM_SPACE = 6.0
const ZOOM_ROW = Point(3 * ZOOM_BUTTON.x + 2 * ZOOM_SPACE, ZOOM_BUTTON.y)
# Between the map and the zoom buttons.
const ZOOM_GAP = 8.0

# The size of the minimap on the screen, or nothing when the whole level is in sight.
function map_size(view::View)
    can_scroll_up(view) || can_scroll_across(view) || return nothing
    shown = board(view)
    height = clamp(0.45 * shown.height, LEAST_MAP_HEIGHT, MOST_MAP_HEIGHT)
    scale = min(0.3 * shown.width / view.world.x, height / view.world.y)
    return scale * view.world
end

"Where the panel with the map and the zoom buttons is on the screen, border and all."
function map_panel(view::View)
    size = map_size(view)
    inside = size === nothing ? ZOOM_ROW : Point(max(size.x, ZOOM_ROW.x), size.y + ZOOM_GAP + ZOOM_ROW.y)
    outside = inside + Point(2 * MAP_BORDER, 2 * MAP_BORDER)
    shown = board(view)
    # Top right, as baskets are usually low on the right and the sky above them empty.
    usual = Point(shown.width - outside.x - (MAP_MARGIN - MAP_BORDER), MAP_MARGIN - MAP_BORDER)
    corner = something(view.map_corner, usual)
    # Whole pixels keep the picture sharp.
    x = clamp(round(corner.x), 0, floor(room(view).x - outside.x))
    y = clamp(round(corner.y), 0, floor(room(view).y - outside.y))
    return Area(x, y, outside.x, outside.y)
end

"Where the minimap is on the screen, without its border, or nothing when the whole level is in sight."
function minimap_area(view::View)
    size = map_size(view)
    size === nothing && return nothing
    area = map_panel(view)
    x = area.x + MAP_BORDER + round((area.width - 2 * MAP_BORDER - size.x) / 2)
    return Area(x, area.y + MAP_BORDER, size.x, size.y)
end

to_minimap(view::View, area::Area, p::Point) = Point(
    area.x + area.width * clamp(p.x / view.world.x, 0, 1),
    area.y + area.height * (1 - clamp(p.y / view.world.y, 0, 1)),
)

"The part of the minimap that is in sight on the board, or nothing without a minimap."
function minimap_frame(view::View)
    area = minimap_area(view)
    area === nothing && return nothing
    shown = board(view)
    top_left = to_minimap(view, area, to_world(view, Point(0, 0)))
    bottom_right = to_minimap(view, area, to_world(view, Point(shown.width, shown.height)))
    size = bottom_right - top_left
    return Area(top_left.x, top_left.y, size.x, size.y)
end

function map_tool_at(view::View, at::Point)
    map = minimap_area(view)
    map !== nothing && contains(map, at) && return MAP
    is_on_button = zoom_action_at(view, at) !== nothing
    return contains(map_panel(view), at) && !is_on_button ? MAP_EDGE : NO_TOOL
end

function look_at_map!(view::View, at::Point)
    area = minimap_area(view)
    area === nothing && return nothing
    across, down = (at.x - area.x) / area.width, (at.y - area.y) / area.height
    place = Point(across * view.world.x, (1 - down) * view.world.y)
    scroll!(view, place - to_world(view, middle_of(board(view))))
    return nothing
end
