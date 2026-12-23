# Puzzle files are read while the package is compiled, so the game itself needs no files.

using TOML: TOML

to_point(at) = Point(at[1], at[2])

# The value of an enum that is written in lower case in the file.
function read_word(choices::Type, word)
    for choice in instances(choices)
        lowercase(string(choice)) == word && return choice
    end
    return error("unknown $(lowercase(string(nameof(choices)))): \"$word\"")
end

function read_part(d)
    kind = get(d, "kind", "")
    x, y = get(d, "at", (0, 0))
    angle = deg2rad(get(d, "angle", 0))
    kind == "floor" && return Floor(d["height"])
    kind == "ball" && return Ball(x, y, d["radius"])
    kind == "ramp" && return Ramp(x, y, angle, d["length"], read_word(Material, get(d, "material", "wood")))
    kind == "seesaw" && return Seesaw(x, y, angle, d["length"])
    kind == "brick" && return Brick(x, y, angle, get(d, "length", BRICK_WIDTH))
    kind == "basket" && return Basket(x, y, d["width"], d["height"])
    kind == "balloon" && return Balloon(x, y, d["radius"])
    kind == "opening" && return Opening(x, y, d["width"])
    kind == "spikes" && return Spikes(x, y, d["length"])
    kind == "prop" && return Prop(x, y, d["width"], d["height"], d["picture"], get(d, "solid", false), angle)
    return error("unknown kind of part: \"$kind\"")
end

function read_step(d)
    haskey(d, "move") && return Step(MOVE, d["move"]; to=to_point(d["to"]))
    haskey(d, "take") && return Step(TAKE, d["take"]; to=to_point(d["to"]))
    haskey(d, "turn") &&
        return Step(TURN, d["turn"]; turns=get(d, "clockwise", 0) - get(d, "anticlockwise", 0))
    haskey(d, "resize") && return Step(RESIZE, d["resize"]; length=d["length"])
    return error("a step needs move, take, turn or resize: $d")
end

read_hint(h) = Hint(haskey(h, "until") ? read_word(Progress, h["until"]) : nothing, h["text"])

function read_bonus(d)
    crown = haskey(d, "crown") ? to_point(d["crown"]) : nothing
    most_parts, broken_bricks = get(d, "most_parts", typemax(Int)), get(d, "broken_bricks", 0)
    toucher = get(d, "crown_for", "ball")
    toucher in ("ball", "brick") || error("a crown is for a ball or a brick, not $toucher")
    size = Float64(get(d, "crown_size", CROWN_SIZE))
    return Bonus(d["goal"]; most_parts, crown, broken_bricks, is_for_bricks=toucher == "brick", crown_size=size)
end

"    read_puzzle(text)\n\nThe puzzle described by `text` in the format of the files in `adventures`."
function read_puzzle(text::String)
    d = TOML.parse(text)
    list(key) = get(d, key, [])
    named(key) = [p["name"] => read_part(p) for p in list(key)]
    return Puzzle(
        d["title"],
        d["goal"];
        world=to_point(get(d, "world", (USUAL_WORLD.x, USUAL_WORLD.y))),
        fixed=Part[read_part(p) for p in list("fixed")],
        movable=named("movable"),
        inventory=named("inventory"),
        controls=haskey(d, "controls") ? Control[read_word(Control, c) for c in d["controls"]] :
                 collect(instances(Control)),
        hints=Hint[read_hint(h) for h in list("hint")],
        solutions=Solution[Solution(s["title"], read_step.(s["steps"])) for s in list("solution")],
        bonus=haskey(d, "bonus") ? read_bonus(d["bonus"]) : nothing,
        wiggle_room=get(d, "wiggle_room", WIGGLE_ROOM),
        is_draft=get(d, "draft", false),
        background=get(d, "background", ""),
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

read_controls(words) = Control[read_word(Control, word) for word in words]

"""
    read_adventure(folder)

The puzzles in `folder`, in the order of their file names. `adventure.toml` says which puzzle unlocks which
controls, or "precision": from then on solutions need less wiggle room. A puzzle file names only the
controls that it alone has.
"""
# `reading` gives the file to read in place of a puzzle's own, such as one with edits not saved yet.
function read_adventure(folder::String; reading::Function=identity)
    include_dependency(folder)
    settings = TOML.parsefile(joinpath(folder, "adventure.toml"))
    unlocking = get(settings, "unlocks", Dict{String,Any}())
    names = [splitext(file)[1] for file in sort(readdir(folder)) if endswith(file, ".toml")]
    filter!(!=("adventure"), names)
    for name in keys(unlocking)
        name in names || error("no puzzle \"$name\" in $folder, so it cannot unlock anything")
    end
    puzzles, unlocks, precise = Puzzle[], Vector{Control}[], Bool[]
    for name in names
        path = joinpath(folder, name * ".toml")
        include_dependency(path)
        text = read(reading(path), String)
        own = read_controls(get(TOML.parse(text), "controls", String[]))
        puzzle = read_puzzle(text)
        push!(puzzles, with_controls(owned_pictures(puzzle, basename(folder)), own))
        words = get(unlocking, name, String[])
        push!(unlocks, read_controls(filter(!=(PRECISION), words)))
        push!(precise, PRECISION in words)
    end
    return Adventure(settings["title"], with_precision(with_unlocks(puzzles, unlocks), precise))
end

const ADVENTURE_FOLDER = normpath(joinpath(@__DIR__, "..", "..", "adventures"))
const ADVENTURES = [read_adventure(joinpath(ADVENTURE_FOLDER, name)) for name in ("oupas-workshop",)]

"    puzzle_folder(is_packaged)\n\nWhere to read the puzzles again while playing: only from a checkout, where they may be changed."
puzzle_folder(is_packaged::Bool) = is_packaged ? "" : joinpath(ADVENTURE_FOLDER, "oupas-workshop")

without_drafts(adventure::Adventure) = Adventure(adventure.title, filter(puzzle -> !puzzle.is_draft, adventure.puzzles))

"    adventures()\n\nEvery adventure; the packaged game leaves out puzzles that are still drafts."
adventures() = IS_TRIMMED ? map(without_drafts, ADVENTURES) : ADVENTURES
