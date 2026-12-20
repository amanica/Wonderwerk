# The whole level in small, on top of the board, when it does not fit there. Its border moves it.

const LEAST_MAP_HEIGHT = 180.0
const MOST_MAP_HEIGHT = 260.0
const MAP_BORDER = 8.0
# Between the map and the edge of the board, with room for the scroll bars.
const MAP_MARGIN = 24.0

"Where the minimap is on the screen, without its border, or nothing when the whole level is in sight."
function minimap_area(view::View)
    can_scroll_up(view) || can_scroll_across(view) || return nothing
    shown = board(view)
    height = clamp(0.45 * shown.height, LEAST_MAP_HEIGHT, MOST_MAP_HEIGHT)
    scale = min(0.3 * shown.width / view.world.x, height / view.world.y)
    size = scale * view.world
    usual = Point(shown.width, shown.height) - size - Point(MAP_MARGIN, MAP_MARGIN)
    corner = something(view.map_corner, usual)
    # Whole pixels keep the picture sharp.
    x = clamp(round(corner.x), MAP_BORDER, floor(room(view).x - size.x - MAP_BORDER))
    y = clamp(round(corner.y), MAP_BORDER, floor(room(view).y - size.y - MAP_BORDER))
    return Area(x, y, size.x, size.y)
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

with_border(area::Area) = Area(
    area.x - MAP_BORDER,
    area.y - MAP_BORDER,
    area.width + 2 * MAP_BORDER,
    area.height + 2 * MAP_BORDER,
)

map_tool_at(::Nothing, ::Point) = NO_TOOL
map_tool_at(area::Area, at::Point) =
    contains(area, at) ? MAP : contains(with_border(area), at) ? MAP_EDGE : NO_TOOL

function look_at_map!(view::View, at::Point)
    area = minimap_area(view)
    area === nothing && return nothing
    across, down = (at.x - area.x) / area.width, (at.y - area.y) / area.height
    place = Point(across * view.world.x, (1 - down) * view.world.y)
    scroll!(view, place - to_world(view, middle_of(board(view))))
    return nothing
end
