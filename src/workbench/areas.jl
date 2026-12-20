"A rectangle on the screen."
struct Area
    x::Float64
    y::Float64
    width::Float64
    height::Float64
end

middle_of(area::Area) = Point(area.x + area.width / 2, area.y + area.height / 2)
contains(area::Area, p::Point) =
    area.x <= p.x <= area.x + area.width && area.y <= p.y <= area.y + area.height

# Places in the panel, for a window of the usual size. They move along with the panel.
const PLAY_BUTTON = Area(916, 170, 188, 68)
const RESET_BUTTON = Area(916, 246, 84, 36)
const START_OVER_BUTTON = Area(1008, 246, 96, 36)
const SPEED_SLIDER = Area(916, 290, 84, 36)
const CLOSE_BUTTON = Area(1076, 12, 28, 28)
const NEXT_BUTTON = Area(1008, 290, 96, 36)
inventory_slot(index::Int) = Area(916, 364 + 68 * (index - 1), 188, 60)
