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
# Beside the help and close buttons, above the title.
const SAVES_BUTTON = Area(974, 12, 28, 28)
const SAVE_NOW_BUTTON = Area(1008, 12, 28, 28)
# In the top left corner of the board, where nothing else is.
const BROKEN_COUNT = Area(12, 10, 110, 24)
const BROKEN_CROWN = Area(126, 9, 28, 26)
# Just right of the word Inventory.
const INVENTORY_CROWN = Area(1022, 336, 28, 26)
const NEXT_BUTTON = Area(1008, 290, 96, 36)
inventory_slot(index::Int) = Area(916, 364 + 68 * (index - 1), 188, 60)

# Below Restart, beside Next, in a draft puzzle that can be edited.
const EDIT_BUTTON = Area(916, 290, 84, 36)
# The editor's panel, which nothing pushes down.
const EDITOR_PLAY_BUTTON = Area(916, 170, 188, 44)
# Beside the help button, where saving is while playing too.
const UNDO_BUTTON = Area(940, 12, 28, 28)
const REDO_BUTTON = Area(974, 12, 28, 28)
const SAVE_BUTTON = SAVE_NOW_BUTTON
const ROLE_BUTTON = Area(916, 222, 188, 36)
const EDITOR_RESET_BUTTON = Area(916, 266, 188, 36)
# Where the words above the boxes stand.
const ADD_TITLE_TOP = 314
# A box with a picture for each kind of part, in two columns.
add_button(index::Int) = Area(916 + 98 * mod(index - 1, 2), 340 + 48 * div(index - 1, 2), 90, 42)
