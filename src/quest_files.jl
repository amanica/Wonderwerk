# Quest files are read while the package is compiled, so the game itself needs no files.

using TOML: TOML

to_point(at) = Point(at[1], at[2])

function read_part(d)
    kind = get(d, "kind", "")
    x, y = get(d, "at", (0, 0))
    angle = deg2rad(get(d, "angle", 0))
    kind == "floor" && return Floor(d["height"])
    kind == "ball" && return Ball(x, y, d["radius"])
    kind == "ramp" && return Ramp(x, y, angle, d["length"])
    kind == "seesaw" && return Seesaw(x, y, angle, d["length"])
    kind == "basket" && return Basket(x, y, d["width"], d["height"])
    return error("unknown kind of part: \"$kind\"")
end

function read_step(d)
    haskey(d, "move") && return Step(MOVE, d["move"]; to=to_point(d["to"]))
    haskey(d, "take") && return Step(TAKE, d["take"]; to=to_point(d["to"]))
    haskey(d, "turn") &&
        return Step(TURN, d["turn"]; turns=get(d, "clockwise", 0) - get(d, "anticlockwise", 0))
    return error("a step needs move, take or turn: $d")
end

function read_progress(word)
    for progress in instances(Progress)
        lowercase(string(progress)) == word && return progress
    end
    return error("unknown progress: \"$word\"")
end

"    read_quest(text)\n\nThe quest described by `text` in the format of the files in `quests`."
function read_quest(text::String)
    d = TOML.parse(text)
    list(key) = get(d, key, [])
    named(key) = [p["name"] => read_part(p) for p in list(key)]
    return Quest(
        d["title"],
        d["goal"];
        fixed=Part[read_part(p) for p in list("fixed")],
        movable=named("movable"),
        inventory=named("inventory"),
        hints=Hint[Hint(read_progress(h["until"]), h["text"]) for h in list("hint")],
        solutions=Solution[Solution(s["title"], read_step.(s["steps"])) for s in list("solution")],
    )
end

function read_campaign(folder::String)
    include_dependency(folder)
    quests = Quest[]
    for file in sort(readdir(folder))
        path = joinpath(folder, file)
        include_dependency(path)
        file == "campaign.toml" && continue
        push!(quests, read_quest(read(path, String)))
    end
    return Campaign(TOML.parsefile(joinpath(folder, "campaign.toml"))["title"], quests)
end

const CAMPAIGNS = [read_campaign(joinpath(@__DIR__, "..", "quests", name)) for name in ("tutorial",)]

campaigns() = CAMPAIGNS
