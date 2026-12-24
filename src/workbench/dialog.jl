"""
    Dialog(title, width, top, row, columns, most_rows)

A card over the board with a title, a close button and rows in `columns` that scroll by whole rows, such
as the saved layouts or the pictures a prop can have. `top` is the room above the rows; at most
`most_rows` show at once. It can be dragged by its title, and stays on the board.
"""
mutable struct Dialog
    title::String
    width::Float64
    top::Float64
    row::Float64
    columns::Int
    most_rows::Int
    scroll::Float64
    # How far it was moved from the middle of the board, and where the mouse took it.
    shift::Point
    grab::Union{Nothing,Point}
end

Dialog(title::String, width::Real, top::Real, row::Real, columns::Int, most_rows::Int) =
    Dialog(title, width, top, row, columns, most_rows, 0.0, Point(0, 0), nothing)

const DIALOG_TITLE = 40.0
# Between rows, and between the rows and the edge of the card.
const DIALOG_GAP = 6.0
const DIALOG_MARGIN = 12.0

function dialog_area(d::Dialog, shown::Area)
    height = min(shown.height - 40, d.top + d.most_rows * d.row + DIALOG_MARGIN)
    x = round((shown.width - d.width) / 2) + d.shift.x
    y = round((shown.height - height) / 2) + d.shift.y
    x = clamp(x, shown.x, max(shown.x, shown.x + shown.width - d.width))
    y = clamp(y, shown.y, max(shown.y, shown.y + shown.height - height))
    return Area(x, y, d.width, height)
end

dialog_close(d::Dialog, shown::Area) = (area = dialog_area(d, shown); Area(area.x + area.width - 40, area.y + 6, 28, 28))
dialog_title(d::Dialog, shown::Area) = (area = dialog_area(d, shown); Area(area.x, area.y, area.width - 46, DIALOG_TITLE))

"The part of the card that the rows scroll in."
function dialog_list(d::Dialog, shown::Area)
    area = dialog_area(d, shown)
    return Area(area.x, area.y + d.top, area.width, area.height - d.top - DIALOG_GAP)
end

"    dialog_row(d, shown, index)\n\nWhere the `index`th item is, filling the columns of a row before the next."
function dialog_row(d::Dialog, shown::Area, index::Int)
    list = dialog_list(d, shown)
    row, column = divrem(index - 1, d.columns)
    # The scroll bar has room on the right.
    step = (d.width - 2DIALOG_MARGIN - 16 + DIALOG_GAP) / d.columns
    y = list.y + row * d.row - d.scroll
    return Area(list.x + DIALOG_MARGIN + column * step, y, step - DIALOG_GAP, d.row - DIALOG_GAP)
end

"Whether an item is wholly in sight; the rows scroll by whole rows."
function is_row_shown(d::Dialog, shown::Area, index::Int)
    row, list = dialog_row(d, shown, index), dialog_list(d, shown)
    return row.y >= list.y && row.y + row.height <= list.y + list.height
end

row_at(d::Dialog, shown::Area, count::Int, at::Point) =
    findfirst(k -> is_row_shown(d, shown, k) && contains(dialog_row(d, shown, k), at), 1:count)

"    dialog_rows(d, shown, count)\n\nHow many rows are in sight, and how many rows `count` items fill."
dialog_rows(d::Dialog, shown::Area, count::Int) =
    floor(Int, (dialog_list(d, shown).height + DIALOG_GAP) / d.row), cld(count, d.columns)

"The track down the side of the rows, only when they do not all fit."
function dialog_scroll_bar(d::Dialog, shown::Area, count::Int)
    in_sight, all = dialog_rows(d, shown, count)
    all <= in_sight && return nothing
    list = dialog_list(d, shown)
    return Area(list.x + list.width - 19, list.y, 8, list.height)
end

"The part of the scroll bar that stands for the rows in sight."
function dialog_knob(d::Dialog, shown::Area, count::Int, bar::Area)
    in_sight, all = dialog_rows(d, shown, count)
    height = bar.height * in_sight / all
    first = round(Int, d.scroll / d.row)
    return Area(bar.x, bar.y + (bar.height - height) * first / (all - in_sight), bar.width, height)
end

function scroll_dialog!(d::Dialog, shown::Area, count::Int, rows::Int)
    in_sight, all = dialog_rows(d, shown, count)
    d.scroll = d.row * clamp(round(Int, d.scroll / d.row) + rows, 0, max(0, all - in_sight))
    return nothing
end

is_on_dialog_title(d::Dialog, shown::Area, at::Point) = contains(dialog_title(d, shown), at)
grab_dialog!(d::Dialog, at::Point) = (d.grab = at - d.shift; nothing)
release_dialog!(d::Dialog) = (d.grab = nothing; nothing)

"    drag_dialog!(d, shown, at)\n\nMove the card along with the mouse, once its title was taken."
function drag_dialog!(d::Dialog, shown::Area, at::Point)
    grab = d.grab
    grab === nothing && return nothing
    before, area = d.shift, dialog_area(d, shown)
    d.shift = at - grab
    # Kept to where the card can go, and held there, so that it moves back at once when the mouse does.
    moved = dialog_area(d, shown)
    d.shift = before + Point(moved.x - area.x, moved.y - area.y)
    d.grab = at - d.shift
    return nothing
end

"Blue where it can be dragged, as the inventory editor and the minimap's edge."
is_dialog_lit(d::Dialog, shown::Area, at::Point) = d.grab !== nothing || is_on_dialog_title(d, shown, at)

function dialog_tip(d::Dialog, shown::Area, count::Int, at::Point)
    contains(dialog_close(d, shown), at) && return "Close (ESC)"
    is_on_dialog_title(d, shown, at) && return "Drag to move it"
    bar = dialog_scroll_bar(d, shown, count)
    bar !== nothing && contains(Area(bar.x - 4, bar.y, bar.width + 8, bar.height), at) && return "The mouse wheel scrolls"
    return ""
end
