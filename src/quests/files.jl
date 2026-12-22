# Quest files are read while the package is compiled, so the game itself needs no files.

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

"    read_quest(text)\n\nThe quest described by `text` in the format of the files in `quests`."
function read_quest(text::String)
    d = TOML.parse(text)
    list(key) = get(d, key, [])
    named(key) = [p["name"] => read_part(p) for p in list(key)]
    return Quest(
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
    )
end

with_controls(q::Quest, controls::Vector{Control}) =
    Quest(q.title, q.goal, q.world, q.fixed, q.movable, q.inventory, controls, q.hints, q.solutions, q.bonus, q.wiggle_room, q.is_draft)

"    with_unlocks(quests, unlocks)\n\nThe quests, each also with the controls that it or an earlier one unlocks."
function with_unlocks(quests::Vector{Quest}, unlocks::Vector{Vector{Control}})
    unlocked = Control[]
    return map(quests, unlocks) do q, more
        unlocked = union(unlocked, more)
        return with_controls(q, union(q.controls, unlocked))
    end
end

with_wiggle_room(q::Quest, room::Int) =
    Quest(q.title, q.goal, q.world, q.fixed, q.movable, q.inventory, q.controls, q.hints, q.solutions, q.bonus, room, q.is_draft)

# Unlocked like a control: from then on parts have to be placed this precisely, in pixels.
const PRECISION = "precision"
const PRECISE_WIGGLE_ROOM = 5

function with_precision(quests::Vector{Quest}, is_unlocking::Vector{Bool})
    room = WIGGLE_ROOM
    return map(quests, is_unlocking) do q, unlocks
        unlocks && (room = PRECISE_WIGGLE_ROOM)
        # A quest that is meant to be fiddly asks for less itself.
        return with_wiggle_room(q, min(room, q.wiggle_room))
    end
end

read_controls(words) = Control[read_word(Control, word) for word in words]

"""
    read_campaign(folder)

The quests in `folder`, in the order of their file names. `campaign.toml` says which quest unlocks which
controls, or "precision": from then on solutions need less wiggle room. A quest file names only the
controls that it alone has.
"""
function read_campaign(folder::String)
    include_dependency(folder)
    settings = TOML.parsefile(joinpath(folder, "campaign.toml"))
    unlocking = get(settings, "unlocks", Dict{String,Any}())
    names = [splitext(file)[1] for file in sort(readdir(folder)) if endswith(file, ".toml")]
    filter!(!=("campaign"), names)
    for name in keys(unlocking)
        name in names || error("no quest \"$name\" in $folder, so it cannot unlock anything")
    end
    quests, unlocks, precise = Quest[], Vector{Control}[], Bool[]
    for name in names
        path = joinpath(folder, name * ".toml")
        include_dependency(path)
        text = read(path, String)
        own = read_controls(get(TOML.parse(text), "controls", String[]))
        push!(quests, with_controls(read_quest(text), own))
        words = get(unlocking, name, String[])
        push!(unlocks, read_controls(filter(!=(PRECISION), words)))
        push!(precise, PRECISION in words)
    end
    return Campaign(settings["title"], with_precision(with_unlocks(quests, unlocks), precise))
end

const QUESTS = normpath(joinpath(@__DIR__, "..", "..", "quests"))
const CAMPAIGNS = [read_campaign(joinpath(QUESTS, name)) for name in ("tutorial",)]

"    quest_folder(is_packaged)\n\nWhere to read the quests again while playing: only from a checkout, where they may be changed."
quest_folder(is_packaged::Bool) = is_packaged ? "" : joinpath(QUESTS, "tutorial")

without_drafts(campaign::Campaign) = Campaign(campaign.title, filter(quest -> !quest.is_draft, campaign.quests))

"    campaigns()\n\nEvery campaign; the packaged game leaves out quests that are still drafts."
campaigns() = IS_TRIMMED ? map(without_drafts, CAMPAIGNS) : CAMPAIGNS
