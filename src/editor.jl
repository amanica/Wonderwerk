# Editing a draft puzzle's parts in the game, and writing them back to its file.
# Positions are in the world.

@enum Role FIXED MOVABLE IN_INVENTORY

"A part of the puzzle being edited: fixed, movable or in the inventory, with the comment above it in the file."
mutable struct EditedPart
    part::Part
    role::Role
    name::String
    comment::String
end

const ROLE_TABLES = (FIXED => "fixed", MOVABLE => "movable", IN_INVENTORY => "inventory")
table(role::Role) = Dict(ROLE_TABLES)[role]

is_part_header(line::AbstractString) = strip(line) in ("[[fixed]]", "[[movable]]", "[[inventory]]")
is_header(line::AbstractString) = startswith(strip(line), "[")
is_comment(line::AbstractString) = startswith(strip(line), "#")

# Each part's comment, in the order of the file, for one table.
function part_comments(lines::Vector{<:AbstractString}, header::String)
    comments = String[]
    for (k, line) in enumerate(lines)
        strip(line) == header || continue
        first = k
        while first > 1 && is_comment(lines[first - 1])
            first -= 1
        end
        push!(comments, join(lines[first:(k - 1)], '\n'))
    end
    return comments
end

"    edited_parts(text)\n\nEvery part in a puzzle file: the fixed ones, then the movable ones, then those in the inventory."
function edited_parts(text::String)
    d = read_toml(text)
    lines = split(text, '\n')
    parts = EditedPart[]
    for (role, key) in ROLE_TABLES
        comments = part_comments(lines, "[[$key]]")
        for (k, p) in enumerate(list_at(d, key))
            push!(parts, EditedPart(read_part(p), role, text_at(p, "name", ""), comments[k]))
        end
    end
    return parts
end

# Whole numbers without a decimal point, as the files are written by hand.
number(x::Real) = isinteger(round(x; digits=2)) ? string(round(Int, x)) : string(round(x; digits=2))
point(p::Point) = "[$(number(p.x)), $(number(p.y))]"

kind_word(::Floor) = "floor"
kind_word(::Ball) = "ball"
kind_word(::Ramp) = "ramp"
kind_word(::Seesaw) = "seesaw"
kind_word(b::Brick) = b.is_wedge ? "wedge" : "brick"
kind_word(::Basket) = "basket"
kind_word(::Balloon) = "balloon"
kind_word(::Opening) = "opening"
kind_word(::Spikes) = "spikes"
kind_word(::Prop) = "prop"

angle_lines(angle::Real) = angle == 0 ? String[] : ["angle = $(number(rad2deg(angle)))"]
size_lines(f::Floor) = ["height = $(number(f.height))"]
size_lines(b::Ball) = ["radius = $(number(b.radius))"]
size_lines(r::Ramp) = [angle_lines(r.angle); "length = $(number(r.length))"; is_hard(r.material) ? ["material = \"steel\""] : String[]]
size_lines(s::Seesaw) = [angle_lines(s.angle); "length = $(number(s.length))"]
size_lines(b::Brick) = [angle_lines(b.angle); b.length == BRICK_WIDTH ? String[] : ["length = $(number(b.length))"]]
size_lines(b::Basket) = ["width = $(number(b.width))", "height = $(number(b.height))"]
size_lines(b::Balloon) = ["radius = $(number(b.radius))"]
size_lines(o::Opening) = ["width = $(number(o.width))"]
size_lines(s::Spikes) = ["length = $(number(s.length))"]
size_lines(p::Prop) = [
    "picture = \"$(last(split(p.picture, '/')))\"";
    angle_lines(p.angle);
    "width = $(number(p.width))";
    "height = $(number(p.height))";
    p.is_solid ? ["solid = true"] : String[]
]

"Where a part is written to be: the middle of a ball or a plank, the middle of the bottom of a basket or a prop."
place_of(::Floor) = Point(0, 0)
place_of(part::Part) = Point(part.x, part.y)

function part_block(edited::EditedPart)
    part = edited.part
    lines = String[]
    isempty(edited.comment) || push!(lines, edited.comment)
    push!(lines, "[[$(table(edited.role))]]")
    edited.role == FIXED || push!(lines, "name = \"$(edited.name)\"")
    push!(lines, "kind = \"$(kind_word(part))\"")
    # The inventory has no places; the player puts its parts.
    part isa Floor || edited.role == IN_INVENTORY || push!(lines, "at = $(point(place_of(part)))")
    append!(lines, size_lines(part))
    return join(lines, '\n')
end

"""
    with_parts(text, parts; crown)

The puzzle file `text` with `parts` in place of its own, where the first of them was. Everything else stays
as it is, the bonus's crown moved to `crown` if one is given.
"""
function with_parts(text::String, parts::Vector{EditedPart}; crown::Union{Nothing,Point}=nothing)
    lines = split(text, '\n')
    # Where each section begins, with the comment above its header.
    starts = Int[]
    for (k, line) in enumerate(lines)
        is_header(line) || continue
        first = k
        while first > 1 && is_comment(lines[first - 1])
            first -= 1
        end
        push!(starts, first)
    end
    kept = String[]
    append!(kept, lines[1:(isempty(starts) ? length(lines) : starts[1] - 1)])
    has_written = false
    for (k, from) in enumerate(starts)
        to = k < length(starts) ? starts[k + 1] - 1 : length(lines)
        section = lines[from:to]
        if is_part_header(section[findfirst(is_header, section)])
            has_written && continue
            has_written = true
            for edited in sort(parts; by=edited -> Int(edited.role))
                push!(kept, part_block(edited), "")
            end
        else
            append!(kept, section)
        end
    end
    if !has_written && !isempty(parts)
        isempty(last(kept)) || push!(kept, "")
        foreach(edited -> push!(kept, part_block(edited), ""), sort(parts; by=edited -> Int(edited.role)))
    end
    written = join(kept, '\n')
    crown === nothing || (written = replace(written, r"^crown = \[.*\]$"m => "crown = $(point(crown))"))
    return written
end

@enum EditAction EDIT_PICTURE EDIT_ANTICLOCKWISE EDIT_SMALLER EDIT_LARGER EDIT_CLOCKWISE EDIT_REMOVE
@enum SizeHandle WIDTH_HANDLE HEIGHT_HANDLE CORNER_HANDLE

"A round button that the mouse pressed and still holds, and how many steps it has taken."
mutable struct SpotDrag
    action::EditAction
    start::Point
    done::Int
end

"The parts and the crown at one moment, written out to tell moments apart."
struct Snapshot
    words::String
    parts::Vector{EditedPart}
    crown::Union{Nothing,Point}
end

copy_edited(edited::EditedPart) = EditedPart(copy_part(edited.part), edited.role, edited.name, edited.comment)
snapshot_words(parts::Vector{EditedPart}, crown::Union{Nothing,Point}) = string(join(part_block.(parts), '\n'), crown)
Snapshot(parts::Vector{EditedPart}, crown::Union{Nothing,Point}) =
    Snapshot(snapshot_words(parts, crown), copy_edited.(parts), crown)

"A draft puzzle's file being edited, and what the mouse holds."
mutable struct Editor
    file::String
    # The adventure the puzzle belongs to, whose props it shows.
    adventure::String
    parts::Vector{EditedPart}
    crown::Union{Nothing,Point}
    # The selected part has the round buttons; the others are selected with it, and change with it.
    selected::Union{Nothing,EditedPart}
    others::Vector{EditedPart}
    held::Union{Nothing,EditedPart}
    is_holding_crown::Bool
    grip::Point
    # The inventory's window on the screen: its top left corner, and whether it shows its parts.
    shelf::Point
    is_shelf_open::Bool
    is_holding_shelf::Bool
    # Whether the selected prop's pictures are shown to pick from, and the card they are on.
    is_picking::Bool
    picker::Dialog
    spot_drag::Union{Nothing,SpotDrag}
    stretch::Union{Nothing,SizeHandle}
    # Two corners of the box being drawn to select what it touches, in the level.
    box::Union{Nothing,Tuple{Point,Point}}
    # Whether Ctrl or Shift was held when the mouse was pressed.
    is_adding::Bool
    is_boxing::Bool
    # The parts as last saved, written as `with_parts` writes them, to tell whether anything changed.
    saved::String
    # Every state of the parts and the crown so far, oldest first, and which of them is shown.
    history::Vector{Snapshot}
    history_at::Int
    # How far each brick in the selection would have turned, had it not kept to the angles a brick can have.
    free_angles::IdDict{EditedPart,Float64}
end

"Where edits are kept until they are saved, so that they can be played while the file stays as it was."
unsaved_copy(file::String) = joinpath(tempdir(), "wonderwerk-edits", replace(abspath(file), r"[/\\:]" => "_"))

"The puzzle's file, or the copy with its edits that were not saved yet."
readable_file(file::String) = isfile(unsaved_copy(file)) ? unsaved_copy(file) : file

function as_saved(file::String)
    text = read(file, String)
    return with_parts(text, edited_parts(text); crown=bonus_crown(read_puzzle(text).bonus))
end

function Editor(file::String, adventure::String=basename(dirname(file)))
    text = read(readable_file(file), String)
    crown = bonus_crown(read_puzzle(text).bonus)
    parts = edited_parts(text)
    return Editor(
        file, adventure, parts, crown, nothing, EditedPart[], nothing, false, Point(0, 0), Point(12, 12),
        true, false, false, picker_dialog(), nothing, nothing, nothing, false, false, as_saved(file),
        [Snapshot(parts, crown)], 1, IdDict{EditedPart,Float64}(),
    )
end

# Edits are only undone one at a time, so a long day of them need not all be kept.
const MOST_SNAPSHOTS = 500

"    remember!(editor)\n\nKeep the parts and the crown as they are now, when they changed, so that this can be undone."
function remember!(editor::Editor)
    words = snapshot_words(editor.parts, editor.crown)
    words == editor.history[editor.history_at].words && return nothing
    resize!(editor.history, editor.history_at)
    push!(editor.history, Snapshot(words, copy_edited.(editor.parts), editor.crown))
    length(editor.history) > MOST_SNAPSHOTS && popfirst!(editor.history)
    editor.history_at = length(editor.history)
    return nothing
end

can_undo(editor::Editor) = editor.history_at > 1
can_redo(editor::Editor) = editor.history_at < length(editor.history)

# Copies, so that changing them leaves the history as it was.
function go_back_to!(editor::Editor, at::Int)
    editor.history_at = at
    moment = editor.history[at]
    editor.parts, editor.crown = copy_edited.(moment.parts), moment.crown
    select!(editor, nothing)
    editor.held, editor.is_holding_crown = nothing, false
    return nothing
end

"    undo!(editor)\n\nGo back to the parts and the crown as they were before the last change."
function undo!(editor::Editor)
    remember!(editor)
    can_undo(editor) && go_back_to!(editor, editor.history_at - 1)
    return nothing
end

"    redo!(editor)\n\nDo again what was undone last."
function redo!(editor::Editor)
    remember!(editor)
    can_redo(editor) && go_back_to!(editor, editor.history_at + 1)
    return nothing
end

edited_text(editor::Editor) = with_parts(read(editor.file, String), editor.parts; crown=editor.crown)
has_unsaved_edits(editor::Editor) = edited_text(editor) != editor.saved

"    save!(editor)\n\nWrite the parts and the crown to the puzzle's file."
function save!(editor::Editor)
    write(editor.file, edited_text(editor))
    rm(unsaved_copy(editor.file); force=true)
    editor.saved = as_saved(editor.file)
    return nothing
end

"    keep!(editor)\n\nKeep the edits that were not saved beside the file, where playing and editing it again find them."
function keep!(editor::Editor)
    copy = unsaved_copy(editor.file)
    if has_unsaved_edits(editor)
        mkpath(dirname(copy))
        write(copy, edited_text(editor))
    else
        rm(copy; force=true)
    end
    return nothing
end

# The floor is along the bottom wherever it is dragged; only its height changes.
moved(f::Floor, ::Point) = f
moved(b::Ball, at::Point) = Ball(at.x, at.y, b.radius)
moved(r::Ramp, at::Point) = Ramp(at.x, at.y, r.angle, r.length, r.material)
moved(s::Seesaw, at::Point) = Seesaw(at.x, at.y, s.angle, s.length)
moved(b::Brick, at::Point) = Brick(at.x, at.y, b.angle, b.length, b.is_wedge)
moved(b::Basket, at::Point) = Basket(at.x, at.y, b.width, b.height)
moved(b::Balloon, at::Point) = Balloon(at.x, at.y, b.radius)
moved(o::Opening, at::Point) = Opening(at.x, at.y, o.width)
moved(s::Spikes, at::Point) = Spikes(at.x, at.y, s.length)
moved(p::Prop, at::Point) = Prop(at.x, at.y, p.width, p.height, p.picture, p.is_solid, p.angle)

turned_part(part::Part, ::Int) = part
turned_part(r::Ramp, turns::Int) = Ramp(r.x, r.y, r.angle - turns * TURN_STEP, r.length, r.material)
turned_part(s::Seesaw, turns::Int) = Seesaw(s.x, s.y, s.angle - turns * TURN_STEP, s.length)
turned_part(b::Brick, turns::Int) = Brick(b.x, b.y, b.angle - turns * BRICK_TURN, b.length, b.is_wedge)
turned_part(p::Prop, turns::Int) = Prop(p.x, p.y, p.width, p.height, p.picture, p.is_solid, p.angle - turns * TURN_STEP)

# Each step is about as much as a part's size is usually changed by hand.
resized(f::Floor, steps::Int) = Floor(max(1.0, f.height + 2steps))
resized(b::Ball, steps::Int) = Ball(b.x, b.y, max(6.0, b.radius + 2steps))
resized(r::Ramp, steps::Int) = Ramp(r.x, r.y, r.angle, max(20.0, r.length + 20steps), r.material)
resized(s::Seesaw, steps::Int) = Seesaw(s.x, s.y, s.angle, max(40.0, s.length + 20steps))
resized(b::Brick, steps::Int) = Brick(b.x, b.y, b.angle, clamp(b.length + 20steps, 20.0, BRICK_WIDTH), b.is_wedge)
resized(b::Basket, steps::Int) = Basket(b.x, b.y, max(40.0, b.width + 10steps), b.height)
resized(b::Balloon, steps::Int) = Balloon(b.x, b.y, max(8.0, b.radius + 2steps))
resized(o::Opening, steps::Int) = Opening(o.x, o.y, max(20.0, o.width + 10steps))
resized(s::Spikes, steps::Int) = Spikes(s.x, s.y, max(20.0, s.length + 20steps))
resized(p::Prop, steps::Int) = with_size(p, round(p.width * 1.1^steps), round(p.height * 1.1^steps))

# A prop keeps its middle, around which it turns; a basket stays on what it stands on.
with_size(p::Prop, width::Real, height::Real) =
    Prop(p.x, middle(p).y - height / 2, width, height, p.picture, p.is_solid, p.angle)
with_size(b::Basket, width::Real, height::Real) = Basket(b.x, b.y, width, height)

"The lowest and highest corner of the box around a part, to find and outline it by."
function bounds(part::Part)
    found = outlines(part)
    lo = Point(minimum(o -> minimum(c -> c.x, o.corners) - o.radius, found), minimum(o -> minimum(c -> c.y, o.corners) - o.radius, found))
    hi = Point(maximum(o -> maximum(c -> c.x, o.corners) + o.radius, found), maximum(o -> maximum(c -> c.y, o.corners) + o.radius, found))
    return (lo, hi)
end
bounds(f::Floor) = (Point(-FLOOR_REACH, 0), Point(FLOOR_REACH, f.height))
function bounds(p::Prop)
    found = corners(p)
    return (Point(minimum(c -> c.x, found), minimum(c -> c.y, found)), Point(maximum(c -> c.x, found), maximum(c -> c.y, found)))
end
bounds(o::Opening) = (Point(o.x - o.width / 2, o.y - 8), Point(o.x + o.width / 2, o.y + 8))
bounds(b::Basket) = (Point(b.x - b.width / 2, b.y), Point(b.x + b.width / 2, b.y + b.height))

is_touched(part::Union{Ball,Ramp,Seesaw,Brick}, at::Point) = touches(part, at)
function is_touched(part::Part, at::Point)
    lo, hi = bounds(part)
    return lo.x - 4 <= at.x <= hi.x + 4 && lo.y - 4 <= at.y <= hi.y + 4
end

is_in_box(part::Union{Ball,Ramp,Seesaw,Brick}, lo::Point, hi::Point) =
    any(outline -> is_in_box(outline, lo, hi), outlines(part))
function is_in_box(part::Part, lo::Point, hi::Point)
    low, high = bounds(part)
    return low.x <= hi.x && lo.x <= high.x && low.y <= hi.y && lo.y <= high.y
end

# Within its radius of the box, or with the box inside it.
function is_in_box(outline::Outline, lo::Point, hi::Point)
    corners = outline.corners
    sides = length(corners) == 1 ? [(only(corners), only(corners))] : [(c, corners[mod1(k + 1, length(corners))]) for (k, c) in enumerate(corners)]
    any(((a, b),) -> distance_to_box(a, b, lo, hi) <= outline.radius, sides) && return true
    return length(corners) >= 3 && is_near_inside(corners, lo, 0.0)
end

box_corners(lo::Point, hi::Point) = [lo, Point(hi.x, lo.y), hi, Point(lo.x, hi.y)]

# How far the line from `a` to `b` is from the box; nothing when it crosses it.
function distance_to_box(a::Point, b::Point, lo::Point, hi::Point)
    is_inside(p) = lo.x <= p.x <= hi.x && lo.y <= p.y <= hi.y
    (is_inside(a) || is_inside(b)) && return 0.0
    edges = box_corners(lo, hi)
    any(k -> do_cross(a, b, edges[k], edges[mod1(k + 1, 4)]), 1:4) && return 0.0
    to_box(p) = distance(p, Point(clamp(p.x, lo.x, hi.x), clamp(p.y, lo.y, hi.y)))
    return min(to_box(a), to_box(b), minimum(c -> distance_to_line(c, a, b), edges))
end

side_of(p::Point, a::Point, b::Point) = (b.x - a.x) * (p.y - a.y) - (b.y - a.y) * (p.x - a.x)
do_cross(a::Point, b::Point, c::Point, d::Point) =
    side_of(c, a, b) * side_of(d, a, b) <= 0 && side_of(a, c, d) * side_of(b, c, d) <= 0

function distance_to_line(p::Point, a::Point, b::Point)
    along = b - a
    length2 = along.x^2 + along.y^2
    length2 == 0 && return distance(p, a)
    t = clamp(((p.x - a.x) * along.x + (p.y - a.y) * along.y) / length2, 0.0, 1.0)
    return distance(p, a + t * along)
end

const CROWN_REACH = 24.0

# The part added last lies on top; the floor, which is under everything, comes last.
function part_at(editor::Editor, at::Point)
    on_board(edited) = edited.role != IN_INVENTORY && is_touched(edited.part, at)
    index = findlast(edited -> !(edited.part isa Floor) && on_board(edited), editor.parts)
    index === nothing && (index = findlast(on_board, editor.parts))
    return index === nothing ? nothing : editor.parts[index]
end

"    chosen(editor)\n\nThe selected parts, the one with the round buttons last."
chosen(editor::Editor) = editor.selected === nothing ? EditedPart[] : [editor.others; editor.selected]

"    select!(editor, edited)\n\nSelect only `edited`, or nothing."
function select!(editor::Editor, edited::Union{Nothing,EditedPart})
    editor.selected = edited
    empty!(editor.others)
    empty!(editor.free_angles)
    return nothing
end

# Unselect one part; another selected part gets the round buttons.
function unselect!(editor::Editor, edited::EditedPart)
    filter!(other -> other !== edited, editor.others)
    editor.selected === edited && (editor.selected = isempty(editor.others) ? nothing : pop!(editor.others))
    return nothing
end

# The part gets the round buttons, and the others stay selected.
function make_main!(editor::Editor, edited::EditedPart)
    previous = editor.selected
    filter!(other -> other !== edited, editor.others)
    previous === nothing || previous === edited || push!(editor.others, previous)
    editor.selected = edited
    return nothing
end

"""
    grab!(editor, at; is_adding=false)

Take hold of the crown or the part at `at` and select it, or select nothing. A part that is selected with others
keeps them selected, to move them together. Adding, a part joins the selection, or leaves it if it was in it.
"""
function grab!(editor::Editor, at::Point; is_adding::Bool=false)
    crown = editor.crown
    if crown !== nothing && distance(crown, at) <= CROWN_REACH
        editor.is_holding_crown, editor.grip = true, crown - at
        return nothing
    end
    edited = part_at(editor, at)
    is_chosen = edited !== nothing && any(other -> other === edited, chosen(editor))
    if is_adding && is_chosen
        unselect!(editor, edited)
        return nothing
    end
    is_adding && edited === nothing && return nothing
    is_adding || is_chosen ? make_main!(editor, edited) : select!(editor, edited)
    editor.held = edited
    edited === nothing || (editor.grip = place_of(edited.part) - at)
    return nothing
end

"    start_box!(editor, at)\n\nStart drawing a box at `at` in the level, to select what it touches."
function start_box!(editor::Editor, at::Point)
    select!(editor, nothing)
    editor.box = (at, at)
    return nothing
end

function drag!(editor::Editor, to::Point)
    box = editor.box
    box === nothing || (editor.box = (first(box), to); return nothing)
    # Whole pixels, as the files are written by hand.
    place = Point(round(to.x + editor.grip.x), round(to.y + editor.grip.y))
    editor.is_holding_crown && (editor.crown = place)
    held = editor.held
    held === nothing && return nothing
    by = place - place_of(held.part)
    together = any(other -> other === held, chosen(editor)) ? chosen(editor) : [held]
    foreach(edited -> edited.part = moved(edited.part, place_of(edited.part) + by), together)
    return nothing
end

function release!(editor::Editor)
    box = editor.box
    box === nothing || select_in_box!(editor, box...)
    editor.box = nothing
    editor.held = nothing
    editor.is_holding_crown = false
    return nothing
end

# The floor lies under everything, so a box would always take it along.
function select_in_box!(editor::Editor, from::Point, to::Point)
    lo, hi = Point(min(from.x, to.x), min(from.y, to.y)), Point(max(from.x, to.x), max(from.y, to.y))
    touched = filter(editor.parts) do edited
        return edited.role != IN_INVENTORY && !(edited.part isa Floor) && is_in_box(edited.part, lo, hi)
    end
    select!(editor, isempty(touched) ? nothing : pop!(touched))
    append!(editor.others, touched)
    return nothing
end

const ADDED_KINDS = ["ball", "ramp", "steel ramp", "seesaw", "brick", "wedge", "basket", "balloon", "spikes", "opening", "prop", "floor"]

"The props an adventure has pictures of, by their names in a puzzle file."
prop_names(adventure::String) =
    sort!([String(last(split(name, '/'))) for name in keys(PROP_PICTURES) if startswith(name, adventure * "/")])

function new_part(editor::Editor, kind::String, at::Point)
    kind == "ball" && return Ball(at.x, at.y, 18)
    kind == "ramp" && return Ramp(at.x, at.y, 0, 160)
    kind == "steel ramp" && return Ramp(at.x, at.y, 0, 160, STEEL)
    kind == "seesaw" && return Seesaw(at.x, at.y, 0, 240)
    kind == "brick" && return Brick(at.x, at.y, 0)
    kind == "wedge" && return Brick(at.x, at.y, 0, BRICK_WIDTH, true)
    kind == "basket" && return Basket(at.x, at.y, 110, 60)
    kind == "balloon" && return Balloon(at.x, at.y, 30)
    kind == "spikes" && return Spikes(at.x, at.y, 100)
    kind == "opening" && return Opening(at.x, at.y, 120)
    kind == "floor" && return Floor(6)
    pictures = prop_names(editor.adventure)
    return Prop(at.x, at.y, 100, 100, isempty(pictures) ? "" : first(pictures), false)
end

"    add!(editor, kind, at)\n\nAdd a fixed part of a kind in `ADDED_KINDS` at `at`, and select it."
function add!(editor::Editor, kind::String, at::Point)
    edited = EditedPart(new_part(editor, kind, at), FIXED, "", "")
    push!(editor.parts, edited)
    select!(editor, edited)
    return nothing
end

# Named after its kind, with a number when another part has that name already.
function free_name(editor::Editor, part::Part)
    word = part isa Ramp && is_hard(part.material) ? "steel ramp" : kind_word(part)
    taken = Set(edited.name for edited in editor.parts)
    word in taken || return word
    return string(word, " ", findfirst(k -> "$word $k" ∉ taken, 2:typemax(Int)) + 1)
end

"    change_role!(editor)\n\nMake the selected part on the board movable, or fixed again."
function change_role!(editor::Editor)
    edited = editor.selected
    (edited === nothing || !(edited.part isa Movable) || edited.role == IN_INVENTORY) && return nothing
    edited.role = edited.role == FIXED ? MOVABLE : FIXED
    edited.role == MOVABLE && isempty(edited.name) && (edited.name = free_name(editor, edited.part))
    return nothing
end

"""
    turn!(editor, turns)

Turn the selected part; clockwise when `turns` is positive. Parts selected together turn around their middle
in the steps of a plank; a brick among them takes the angle it can have nearest to where it would be.
"""
function turn!(editor::Editor, turns::Int)
    edited = editor.selected
    edited === nothing && return nothing
    if isempty(editor.others)
        foreach(copy -> copy.part = turned_part(copy.part, turns), copies(editor, edited))
        return nothing
    end
    angle = -turns * TURN_STEP
    around = middle_of_parts(chosen(editor))
    for other in chosen(editor)
        at = box_middle(other.part)
        put = shifted(other.part, around + rotated(at - around, angle) - at)
        other.part = put isa Brick ? brick_turned(editor, other, put, angle) : turned_by(put, angle)
    end
    return nothing
end

function brick_turned(editor::Editor, edited::EditedPart, brick::Brick, angle::Real)
    free = get(editor.free_angles, edited, brick.angle) + angle
    editor.free_angles[edited] = free
    return Brick(brick.x, brick.y, BRICK_TURN * round(free / BRICK_TURN), brick.length, brick.is_wedge)
end

"""
    resize!(editor, steps)

Make the selected part larger, or smaller when `steps` is negative. Parts selected together all grow as much as
the one with the round buttons, and spread out from their middle as much, so that what fits together still does.
Bricks keep their size, and only move; the first other part sets how much the rest grows.
"""
function Base.resize!(editor::Editor, steps::Int)
    edited = editor.selected
    edited === nothing && return nothing
    if isempty(editor.others)
        foreach(copy -> copy.part = resized(copy.part, steps), copies(editor, edited))
        return nothing
    end
    parts = chosen(editor)
    leader = findlast(other -> !(other.part isa Brick), parts)
    # Bricks alone only spread out, a tenth for each step.
    scale = leader === nothing ? 1.1^steps : extent(resized(parts[leader].part, steps)) / extent(parts[leader].part)
    around = middle_of_parts(chosen(editor))
    for other in chosen(editor)
        at = box_middle(other.part)
        grown = scaled(other.part, scale)
        other.part = shifted(grown, around + scale * (at - around) - box_middle(grown))
    end
    return nothing
end

"    remove!(editor)\n\nTake the selected parts out of the puzzle."
function remove!(editor::Editor)
    gone = chosen(editor)
    filter!(other -> !any(edited -> edited === other, gone), editor.parts)
    select!(editor, nothing)
    editor.held = nothing
    return nothing
end

function box_middle(part::Part)
    lo, hi = bounds(part)
    return 0.5 * (lo + hi)
end

"The middle of the box around the middles of `parts`."
function middle_of_parts(parts::Vector{EditedPart})
    at = [box_middle(edited.part) for edited in parts]
    return 0.5 * Point(minimum(p -> p.x, at) + maximum(p -> p.x, at), minimum(p -> p.y, at) + maximum(p -> p.y, at))
end

# Whole pixels, as the files are written by hand.
function shifted(part::Part, by::Point)
    at = place_of(part) + by
    return moved(part, Point(round(at.x), round(at.y)))
end


turned_by(part::Part, ::Real) = part
turned_by(r::Ramp, angle::Real) = Ramp(r.x, r.y, r.angle + angle, r.length, r.material)
turned_by(s::Seesaw, angle::Real) = Seesaw(s.x, s.y, s.angle + angle, s.length)
turned_by(b::Brick, angle::Real) = Brick(b.x, b.y, b.angle + angle, b.length, b.is_wedge)
turned_by(p::Prop, angle::Real) = Prop(p.x, p.y, p.width, p.height, p.picture, p.is_solid, p.angle + angle)

# Whole pixels, as the files are written by hand; a brick is never longer than a whole one.
scaled(f::Floor, ::Real) = f
scaled(b::Ball, by::Real) = Ball(b.x, b.y, round(b.radius * by))
scaled(b::Balloon, by::Real) = Balloon(b.x, b.y, round(b.radius * by))
scaled(r::Ramp, by::Real) = Ramp(r.x, r.y, r.angle, round(r.length * by), r.material)
scaled(s::Seesaw, by::Real) = Seesaw(s.x, s.y, s.angle, round(s.length * by))
scaled(b::Brick, ::Real) = b
scaled(s::Spikes, by::Real) = Spikes(s.x, s.y, round(s.length * by))
scaled(o::Opening, by::Real) = Opening(o.x, o.y, round(o.width * by))
scaled(part::Union{Basket,Prop}, by::Real) = with_size(part, round(part.width * by), round(part.height * by))

"How large a part is, measured as `resized` changes it."
extent(f::Floor) = f.height
extent(b::Union{Ball,Balloon}) = b.radius
extent(part::Union{Ramp,Seesaw,Brick,Spikes}) = part.length
extent(part::Union{Basket,Opening,Prop}) = part.width

"    reset_edits!(editor)\n\nForget what was changed since the puzzle's file was last saved."
function reset_edits!(editor::Editor)
    rm(unsaved_copy(editor.file); force=true)
    text = read(editor.file, String)
    editor.parts = edited_parts(text)
    editor.crown = bonus_crown(read_puzzle(text).bonus)
    select!(editor, nothing)
    editor.held, editor.is_holding_crown = nothing, false
    return nothing
end

can_turn(part::Part) = part isa Union{Ramp,Seesaw,Brick,Prop}

"    pick!(editor, index)\n\nGive the selected prop the picture at `index` in its adventure's list."
function pick!(editor::Editor, index::Int)
    edited = editor.selected
    (edited === nothing || !(edited.part isa Prop)) && return nothing
    p = edited.part
    edited.part = Prop(p.x, p.y, p.width, p.height, prop_names(editor.adventure)[index], p.is_solid, p.angle)
    return nothing
end

"The parts as the editor shows them, in a layout: fixed or not, they are all where the file puts them."
function edited_layout(editor::Editor)
    owned_part(part::Part) = part
    owned_part(p::Prop) = Prop(p.x, p.y, p.width, p.height, owned(editor.adventure, p.picture), p.is_solid, p.angle)
    return Layout(Part[owned_part(edited.part) for edited in editor.parts if edited.role != IN_INVENTORY])
end

# The inventory's window: a title bar to move it by, with a button that folds it, and a row for each kind of
# part in it. Positions here are on the screen.

const SHELF_WIDTH = 220.0
const SHELF_TITLE = 30.0
const SLOT_HEIGHT = 56.0
const SLOT_GAP = 6.0

"What makes two parts in the inventory copies of each other: their name, kind and size."
shape(edited::EditedPart) = (edited.name, kind_word(edited.part), size_lines(edited.part))

"    groups(editor)\n\nThe parts in the inventory, copies together, in the order the first of each was put in."
function groups(editor::Editor)
    found = Vector{EditedPart}[]
    for edited in editor.parts
        edited.role == IN_INVENTORY || continue
        index = findfirst(group -> shape(first(group)) == shape(edited), found)
        index === nothing ? push!(found, [edited]) : push!(found[index], edited)
    end
    return found
end

# Changing a part in the inventory changes its copies, so that they stay copies.
function copies(editor::Editor, edited::EditedPart)
    edited.role == IN_INVENTORY || return [edited]
    return filter(other -> other.role == IN_INVENTORY && shape(other) == shape(edited), editor.parts)
end

shelf_rows(editor::Editor) = max(1, length(groups(editor)))
function shelf_area(editor::Editor)
    at = editor.shelf
    height = editor.is_shelf_open ? SHELF_TITLE + shelf_rows(editor) * (SLOT_HEIGHT + SLOT_GAP) + SLOT_GAP : SHELF_TITLE
    return Area(at.x, at.y, SHELF_WIDTH, height)
end
fold_area(editor::Editor) = Area(editor.shelf.x + SHELF_WIDTH - 28, editor.shelf.y + 4, 22, 22)
title_area(editor::Editor) = Area(editor.shelf.x, editor.shelf.y, SHELF_WIDTH, SHELF_TITLE)
slot_area(editor::Editor, index::Int) = Area(
    editor.shelf.x + 8, editor.shelf.y + SHELF_TITLE + SLOT_GAP + (index - 1) * (SLOT_HEIGHT + SLOT_GAP),
    SHELF_WIDTH - 16, SLOT_HEIGHT,
)
function minus_area(editor::Editor, index::Int)
    slot = slot_area(editor, index)
    return Area(slot.x + slot.width - 54, slot.y + slot.height - 26, 22, 22)
end
function plus_area(editor::Editor, index::Int)
    slot = slot_area(editor, index)
    return Area(slot.x + slot.width - 28, slot.y + slot.height - 26, 22, 22)
end

is_over_shelf(editor::Editor, at::Point) = contains(shelf_area(editor), at)
is_on_shelf_title(editor::Editor, at::Point) = contains(title_area(editor), at) && !contains(fold_area(editor), at)

"    take_new!(editor, kind, at)\n\nHold a new part of a kind in `ADDED_KINDS` at `at`, as if taken from an endless box; select the floor if there is one."
function take_new!(editor::Editor, kind::String, at::Point)
    # A level has one floor, and a second one on top of it would be hard to see.
    floor = findfirst(edited -> edited.part isa Floor, editor.parts)
    if kind == "floor" && floor !== nothing
        select!(editor, editor.parts[floor])
        return nothing
    end
    add!(editor, kind, at)
    editor.held = editor.selected
    editor.grip = Point(0, 0)
    return nothing
end

"""
    press!(editor, at, world)

Press the mouse at `at` on the screen, which is `world` in the level: on the inventory's window, fold it,
take hold of it by its title, change how many there are of a part, or take one out; elsewhere grab the
crown or a part.
"""
function press!(editor::Editor, at::Point, world::Point)
    if !is_over_shelf(editor, at)
        editor.is_boxing ? start_box!(editor, world) : grab!(editor, world; is_adding=editor.is_adding)
        return nothing
    end
    if contains(fold_area(editor), at)
        editor.is_shelf_open = !editor.is_shelf_open
    elseif contains(title_area(editor), at)
        editor.is_holding_shelf, editor.grip = true, editor.shelf - at
    else
        found = groups(editor)
        index = findfirst(k -> contains(slot_area(editor, k), at), eachindex(found))
        index === nothing && return nothing
        group = found[index]
        if contains(plus_area(editor, index), at)
            push!(editor.parts, EditedPart(copy_part(first(group).part), IN_INVENTORY, first(group).name, ""))
        elseif contains(minus_area(editor, index), at)
            remove_part!(editor, last(group))
        else
            take_out!(editor, last(group), world)
        end
    end
    return nothing
end

copy_part(part::Part) = moved(part, place_of(part))

# One copy leaves the inventory for the board, held at `world`.
function take_out!(editor::Editor, edited::EditedPart, world::Point)
    edited.role = MOVABLE
    edited.part = moved(edited.part, world)
    # Last, so that it lies on top.
    filter!(other -> other !== edited, editor.parts)
    push!(editor.parts, edited)
    select!(editor, edited)
    editor.held = edited
    editor.grip = Point(0, 0)
    return nothing
end

function remove_part!(editor::Editor, edited::EditedPart)
    filter!(other -> other !== edited, editor.parts)
    unselect!(editor, edited)
    editor.held === edited && (editor.held = nothing)
    return nothing
end

"    use!(editor, action)\n\nDo what a round button does to the selected part, `times` times; negative undoes it."
function use!(editor::Editor, action::EditAction, times::Int=1)
    if action == EDIT_PICTURE
        editor.is_picking, editor.picker.scroll = true, 0.0
    elseif action == EDIT_REMOVE
        remove!(editor)
    elseif action in (EDIT_SMALLER, EDIT_LARGER)
        resize!(editor, action == EDIT_LARGER ? times : -times)
    else
        turn!(editor, action == EDIT_CLOCKWISE ? times : -times)
    end
    return nothing
end

"    press_spot!(editor, action, at)\n\nPress a round button at `at` on the screen: use it once, and more while it is dragged."
function press_spot!(editor::Editor, action::EditAction, at::Point)
    use!(editor, action)
    action in (EDIT_PICTURE, EDIT_REMOVE) || (editor.spot_drag = SpotDrag(action, at, action == EDIT_SMALLER ? -1 : 1))
    return nothing
end

# The minus button counts in steps larger, since dragging it up or right makes the part larger too.
function drag_spot!(editor::Editor, drag::SpotDrag, at::Point)
    is_smaller = drag.action == EDIT_SMALLER
    is_turn = drag.action in (EDIT_ANTICLOCKWISE, EDIT_CLOCKWISE)
    wanted = (is_turn ? turn_drag_steps : button_drag_steps)(drag.start, at) + (is_smaller ? -1 : 1)
    wanted == drag.done && return nothing
    use!(editor, is_smaller ? EDIT_LARGER : drag.action, wanted - drag.done)
    drag.done = wanted
    return nothing
end

rotated(p::Point, angle::Real) = Point(cos(angle) * p.x - sin(angle) * p.y, sin(angle) * p.x + cos(angle) * p.y)

# Sizes are measured from here, in the part's own upright frame.
stretch_origin(p::Prop) = middle(p)
stretch_origin(b::Basket) = Point(b.x, b.y)
part_angle(p::Prop) = p.angle
part_angle(::Basket) = 0.0
handle_offset(p::Prop, kind::SizeHandle) =
    Point(kind == HEIGHT_HANDLE ? 0 : p.width / 2, kind == WIDTH_HANDLE ? 0 : p.height / 2)
handle_offset(b::Basket, kind::SizeHandle) =
    Point(kind == HEIGHT_HANDLE ? 0 : b.width / 2, kind == WIDTH_HANDLE ? b.height / 2 : b.height)
stretched_size(::Prop, offset::Point) = (2abs(offset.x), 2abs(offset.y))
stretched_size(::Basket, offset::Point) = (2abs(offset.x), offset.y)

"Where a handle that changes the width, the height or both of the selected part is in the level."
handle_place(part::Union{Prop,Basket}, kind::SizeHandle) =
    stretch_origin(part) + rotated(handle_offset(part, kind), part_angle(part))

"    grab_handle!(editor, kind, world)\n\nTake hold of a handle of the selected part at `world` in the level."
function grab_handle!(editor::Editor, kind::SizeHandle, world::Point)
    editor.stretch = kind
    editor.grip = handle_place(editor.selected.part, kind) - world
    return nothing
end

function stretch_to!(editor::Editor, kind::SizeHandle, world::Point)
    edited = editor.selected
    part = edited.part
    part isa Union{Prop,Basket} || return nothing
    offset = rotated(world + editor.grip - stretch_origin(part), -part_angle(part))
    width, height = stretched_size(part, offset)
    width = kind == HEIGHT_HANDLE ? part.width : max(8.0, round(width))
    height = kind == WIDTH_HANDLE ? part.height : max(8.0, round(height))
    edited.part = with_size(part, width, height)
    return nothing
end

"    drag!(editor, at, world)\n\nMove what is held to the mouse, at `at` on the screen and `world` in the level."
function drag!(editor::Editor, at::Point, world::Point)
    drag = editor.spot_drag
    drag === nothing || return drag_spot!(editor, drag, at)
    stretch = editor.stretch
    stretch === nothing || return stretch_to!(editor, stretch, world)
    editor.is_holding_shelf && (editor.shelf = at + editor.grip)
    editor.is_holding_shelf || drag!(editor, world)
    return nothing
end

"""
    drop!(editor, at, is_on_board)

Let go of what is held with the mouse at `at` on the screen: a part dropped on the inventory's window goes in,
one dropped off the board is taken out of the puzzle.
"""
function drop!(editor::Editor, at::Point, is_on_board::Bool)
    held = editor.held
    if held !== nothing && held.part isa Movable && editor.is_shelf_open && is_over_shelf(editor, at)
        put_in!(editor, held)
    elseif held !== nothing && !is_on_board && !is_over_shelf(editor, at)
        remove_part!(editor, held)
    end
    editor.is_holding_shelf = false
    editor.spot_drag, editor.stretch = nothing, nothing
    release!(editor)
    return nothing
end

# A part like one already in the inventory joins its copies; another gets a name of its own.
function put_in!(editor::Editor, edited::EditedPart)
    found = groups(editor)
    edited.role = IN_INVENTORY
    edited.part = moved(edited.part, Point(0, 0))
    same = findfirst(group -> shape(first(group))[2:end] == shape(edited)[2:end], found)
    if same !== nothing
        edited.name = first(found[same]).name
    elseif isempty(edited.name)
        edited.name = free_name(editor, edited.part)
    end
    return nothing
end
