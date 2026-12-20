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
const PLAY_BUTTON = Area(916, 176, 88, 44)
const RESET_BUTTON = Area(1016, 176, 88, 44)
const QUESTS_BUTTON = Area(916, 232, 84, 36)
const START_OVER_BUTTON = Area(1008, 232, 96, 36)
const NEXT_BUTTON = Area(916, 280, 188, 36)
inventory_slot(index::Int) = Area(916, 356 + 68 * (index - 1), 188, 60)
