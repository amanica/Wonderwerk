# Puzzle files are read while the package is compiled, so the game itself needs no files.

# The value of an enum that is written in lower case in the file.
function read_word(::Type{T}, word::String) where {T<:Enum}
    for choice in instances(T)
        lowercase(string(choice)) == word && return choice
    end
    return error("unknown $(lowercase(string(nameof(T)))): \"$word\"")
end

function read_part(d::TomlValue)
    kind = text_at(d, "kind", "")
    at = point_at(d, "at", Point(0, 0))
    x, y = at.x, at.y
    angle = deg2rad(number_at(d, "angle", 0))
    size(key) = number_at(d, key)
    kind == "floor" && return Floor(size("height"))
    kind == "ball" && return Ball(x, y, size("radius"))
    kind == "ramp" && return Ramp(x, y, angle, size("length"), read_word(Material, text_at(d, "material", "wood")))
    kind == "seesaw" && return Seesaw(x, y, angle, size("length"))
    kind == "brick" && return Brick(x, y, angle, number_at(d, "length", BRICK_WIDTH))
    kind == "wedge" && return Brick(x, y, angle, number_at(d, "length", BRICK_WIDTH), true)
    kind == "basket" && return Basket(x, y, size("width"), size("height"))
    kind == "balloon" && return Balloon(x, y, size("radius"))
    kind == "opening" && return Opening(x, y, size("width"))
    kind == "spikes" && return Spikes(x, y, size("length"))
    kind == "prop" &&
        return Prop(x, y, size("width"), size("height"), text_at(d, "picture"), truth_at(d, "solid", false), angle)
    return error("unknown kind of part: \"$kind\"")
end

function read_step(d::TomlValue)
    to() = point_at(d, "to", Point(0, 0))
    has_key(d, "move") && return Step(MOVE, text_at(d, "move"); to=to())
    has_key(d, "take") && return Step(TAKE, text_at(d, "take"); to=to())
    has_key(d, "turn") &&
        return Step(TURN, text_at(d, "turn"); turns=whole_at(d, "clockwise", 0) - whole_at(d, "anticlockwise", 0))
    has_key(d, "resize") && return Step(RESIZE, text_at(d, "resize"); length=number_at(d, "length"))
    return error("a step needs move, take, turn or resize")
end

read_hint(h::TomlValue) = Hint(has_key(h, "until") ? read_word(Progress, text_at(h, "until")) : nothing, text_at(h, "text"))

function read_bonus(d::TomlValue)
    crown = has_key(d, "crown") ? point_at(d, "crown", Point(0, 0)) : nothing
    most_parts, broken_bricks = whole_at(d, "most_parts", typemax(Int)), whole_at(d, "broken_bricks", 0)
    toucher = text_at(d, "crown_for", "ball")
    toucher in ("ball", "brick") || error("a crown is for a ball or a brick, not $toucher")
    size = number_at(d, "crown_size", CROWN_SIZE)
    return Bonus(text_at(d, "goal"); most_parts, crown, broken_bricks, is_for_bricks=toucher == "brick", crown_size=size)
end

"    read_puzzle(text)\n\nThe puzzle described by `text` in the format of the files in `adventures`."
function read_puzzle(text::String)
    d = read_toml(text)
    list(key) = list_at(d, key)
    named(key) = Pair{String,Part}[text_at(p, "name") => read_part(p) for p in list(key)]
    return Puzzle(
        text_at(d, "title"),
        text_at(d, "goal");
        world=point_at(d, "world", USUAL_WORLD),
        fixed=Part[read_part(p) for p in list("fixed")],
        movable=named("movable"),
        inventory=named("inventory"),
        controls=has_key(d, "controls") ? read_controls(words_at(d, "controls")) : collect(instances(Control)),
        hints=Hint[read_hint(h) for h in list("hint")],
        solutions=Solution[Solution(text_at(s, "title"), Step[read_step(t) for t in list_at(s, "steps")]) for s in list("solution")],
        bonus=has_key(d, "bonus") ? read_bonus(table_at(d, "bonus")) : nothing,
        wiggle_room=whole_at(d, "wiggle_room", WIGGLE_ROOM),
        is_draft=truth_at(d, "draft", false),
        background=text_at(d, "background", ""),
    )
end

with_controls(q::Puzzle, controls::Vector{Control}) =
    Puzzle(q.title, q.goal, q.world, q.fixed, q.movable, q.inventory, controls, q.hints, q.solutions, q.bonus, q.wiggle_room, q.is_draft, q.background)

"    with_unlocks(puzzles, unlocks)\n\nThe puzzles, each also with the controls that it or an earlier one unlocks."
function with_unlocks(puzzles::Vector{Puzzle}, unlocks::Vector{Vector{Control}})
    unlocked = Control[]
    return map(puzzles, unlocks) do q, more
        unlocked = union(unlocked, more)
        return with_controls(q, union(q.controls, unlocked))
    end
end

"    owned_pictures(puzzle, adventure)\n\nThe puzzle, with each of its pictures' full name, for an adventure's puzzle."
function owned_pictures(q::Puzzle, adventure::String)
    props = [Prop(p.x, p.y, p.width, p.height, owned(adventure, p.picture), p.is_solid, p.angle) for p in q.fixed.props]
    fixed = copy(q.fixed)
    fixed.props .= props
    background = owned(adventure, q.background)
    return Puzzle(
        q.title, q.goal, q.world, fixed, q.movable, q.inventory, q.controls, q.hints, q.solutions, q.bonus, q.wiggle_room,
        q.is_draft, background,
    )
end

"    owned(adventure, name)\n\nA picture's full name: one without an adventure belongs to the puzzle's own."
owned(adventure::String, name::String) = isempty(name) || occursin('/', name) ? name : "$adventure/$name"

with_wiggle_room(q::Puzzle, room::Int) =
    Puzzle(q.title, q.goal, q.world, q.fixed, q.movable, q.inventory, q.controls, q.hints, q.solutions, q.bonus, room, q.is_draft, q.background)

# Unlocked like a control: from then on parts have to be placed this precisely, in pixels.
const PRECISION = "precision"
const PRECISE_WIGGLE_ROOM = 5

function with_precision(puzzles::Vector{Puzzle}, is_unlocking::Vector{Bool})
    room = WIGGLE_ROOM
    return map(puzzles, is_unlocking) do q, unlocks
        unlocks && (room = PRECISE_WIGGLE_ROOM)
        # A puzzle that is meant to be fiddly asks for less itself.
        return with_wiggle_room(q, min(room, q.wiggle_room))
    end
end

read_controls(words::Vector{String}) = Control[read_word(Control, word) for word in words]

"""
    read_adventure(folder)

The puzzles in `folder`, in the order of their file names. `adventure.toml` says which puzzle unlocks which
controls, or "precision": from then on solutions need less wiggle room. A puzzle file names only the
controls that it alone has.
"""
# `reading` gives the file to read in place of a puzzle's own, such as one with edits not saved yet.
function read_adventure(folder::String; reading::Function=identity)
    include_dependency(folder)
    settings = read_toml(read(joinpath(folder, "adventure.toml"), String))
    unlocking = table_at(settings, "unlocks")
    names = [splitext(file)[1] for file in sort(readdir(folder)) if endswith(file, ".toml")]
    filter!(!=("adventure"), names)
    for name in keys(unlocking.table)
        name in names || error("no puzzle \"$name\" in $folder, so it cannot unlock anything")
    end
    puzzles, unlocks, precise, texts = Puzzle[], Vector{Control}[], Bool[], String[]
    for name in names
        path = joinpath(folder, name * ".toml")
        include_dependency(path)
        text = read(reading(path), String)
        push!(texts, text)
        own = read_controls(words_at(read_toml(text), "controls"))
        puzzle = read_puzzle(text)
        push!(puzzles, with_controls(owned_pictures(puzzle, basename(folder)), own))
        words = words_at(unlocking, name)
        push!(unlocks, read_controls(filter(!=(PRECISION), words)))
        push!(precise, PRECISION in words)
    end
    puzzles = with_precision(with_unlocks(puzzles, unlocks), precise)
    return Adventure(text_at(settings, "title"), puzzles, basename(normpath(folder)), texts)
end

const ADVENTURE_FOLDER = normpath(joinpath(@__DIR__, "..", "..", "adventures"))
const ADVENTURES = [read_adventure(joinpath(ADVENTURE_FOLDER, name)) for name in ("oupas-workshop",)]

"    puzzle_folder(is_packaged)\n\nWhere to read the puzzles again while playing: only from a checkout, where they may be changed."
puzzle_folder(is_packaged::Bool) = is_packaged ? "" : joinpath(ADVENTURE_FOLDER, "oupas-workshop")

function without_drafts(adventure::Adventure)
    kept = findall(puzzle -> !puzzle.is_draft, adventure.puzzles)
    return Adventure(adventure.title, adventure.puzzles[kept], adventure.name, adventure.texts[kept])
end

"    adventures()\n\nEvery adventure; the packaged game leaves out puzzles that are still drafts."
adventures() = IS_TRIMMED ? map(without_drafts, ADVENTURES) : ADVENTURES
