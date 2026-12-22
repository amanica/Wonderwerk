# What the player did in each quest is kept in a folder, with a hash of the quest as it was then.

progress_folder() = joinpath(homedir(), ".wonderwerk")

# FNV-1a: simple, and the same on every computer and Julia version.
const HASH_START = 0xcbf29ce484222325
const HASH_PRIME = 0x00000100000001b3

function mix(hash::UInt64, value::Float64)
    # Adding zero makes -0.0 and 0.0 the same.
    bits = reinterpret(UInt64, value + 0.0)
    for shift in 0:8:56
        hash = (hash ⊻ ((bits >> shift) & 0xff)) * HASH_PRIME
    end
    return hash
end

function mix(hash::UInt64, values::NTuple{N,Float64}) where {N}
    for value in values
        hash = mix(hash, value)
    end
    return hash
end

# The first number tells the kinds apart.
numbers(f::Floor) = (1.0, f.height)
numbers(b::Ball) = (2.0, b.x, b.y, b.radius, b.angle)
numbers(r::Ramp) = (is_hard(r.material) ? 7.0 : 3.0, r.x, r.y, r.angle, r.length)
numbers(s::Seesaw) = (4.0, s.x, s.y, s.angle, s.length)
numbers(b::Basket) = (5.0, b.x, b.y, b.width, b.height)
numbers(b::Balloon) = (8.0, b.x, b.y, b.radius)
numbers(o::Opening) = (9.0, o.x, o.y, o.width)
numbers(s::Spikes) = (10.0, s.x, s.y, s.length)
# A whole brick has the same numbers as before bricks could be shorter.
numbers(b::Brick) = (6.0 + (1 - b.length / BRICK_WIDTH), b.x, b.y, b.angle)

mix_parts(hash::UInt64, parts) = foldl((h, part) -> mix(h, numbers(part)), parts; init=hash)

function mix_named(hash::UInt64, parts::Vector{Named})
    hash = mix(hash, Float64(length(parts)))
    for named in parts
        hash = mix(hash, numbers(named.part))
    end
    return hash
end

"    quest_hash(quest)\n\nChanges when the puzzle changes, but not when only its words do."
function quest_hash(quest::Quest)
    hash = mix(HASH_START, (quest.world.x, quest.world.y))
    fixed = quest.fixed
    hash = mix_parts(hash, fixed.floors)
    hash = mix_parts(hash, fixed.balls)
    hash = mix_parts(hash, fixed.ramps)
    hash = mix_parts(hash, fixed.seesaws)
    hash = mix_parts(hash, fixed.baskets)
    hash = mix_parts(hash, fixed.bricks)
    # Only when there are some, so that older quests keep their hash.
    for parts in (fixed.balloons, fixed.openings, fixed.spikes)
        isempty(parts) || (hash = mix_parts(hash, parts))
    end
    hash = mix_named(hash, quest.movable)
    hash = mix_named(hash, quest.inventory)
    return string(hash; base=16, pad=16)
end

"    bonus_hash(quest)\n\nChanges with the puzzle and with the bonus goal, but not with its words."
function bonus_hash(quest::Quest)
    bonus = quest.bonus
    hash = parse(UInt64, quest_hash(quest); base=16)
    hash = mix(hash, Float64(min(bonus.most_parts, 1_000_000)))
    crown = something(bonus.crown, Point(-1, -1))
    hash = mix(hash, (crown.x, crown.y))
    # Bonus goals from before bricks counted keep their hash.
    bonus.broken_bricks > 0 && (hash = mix(hash, Float64(bonus.broken_bricks)))
    return string(hash; base=16, pad=16)
end

"""
What a player did in one quest, as it is now: a quest whose puzzle changes starts afresh.
The runs and seconds it took to solve it, or to earn its crown, stay 0 until that happens.
"""
mutable struct QuestRecord
    solved::Bool
    crowned::Bool
    # How long the quest was open, and how often its machine was started.
    seconds::Float64
    runs::Int
    seconds_to_solve::Float64
    runs_to_solve::Int
    seconds_to_crown::Float64
    runs_to_crown::Int
end
QuestRecord() = QuestRecord(false, false, 0.0, 0, 0.0, 0, 0.0, 0)

# Lower-case letters and digits, with a dash wherever anything else was.
function slug(words::String)
    out = IOBuffer()
    gap, any_yet = false, false
    for c in lowercase(words)
        if 'a' <= c <= 'z' || '0' <= c <= '9'
            gap && any_yet && write(out, '-')
            write(out, c)
            gap, any_yet = false, true
        else
            gap = true
        end
    end
    return String(take!(out))
end

"    record_file(folder, campaign, quest)\n\nWhere what the player did in `quest` is kept: one file per quest, named after it."
record_file(folder::String, campaign::Campaign, quest::Quest) =
    joinpath(folder, slug(campaign.title), slug(quest.title) * ".txt")

yes_no(is::Bool) = is ? "yes" : "no"

# Anyone can read how this is made, so it only stops changes made by hand in a text editor.
const CHECK_SALT = "Wonderwerk keeps its own score.\n"

function check_text(text::String)
    hash = HASH_START
    for byte in codeunits(CHECK_SALT * text)
        hash = (hash ⊻ byte) * HASH_PRIME
    end
    return string(hash; base=16, pad=16)
end
bonus_text(quest::Quest) = quest.bonus === nothing ? "none" : bonus_hash(quest)

# One "key value" per line, which a person can read too, and last a check of all the lines before it.
function save_record(folder::String, campaign::Campaign, quest::Quest, record::QuestRecord)
    isempty(folder) && return nothing
    file = record_file(folder, campaign, quest)
    try
        mkpath(dirname(file))
        io = IOBuffer()
        println(io, "title ", quest.title)
        println(io, "puzzle ", quest_hash(quest))
        println(io, "bonus ", bonus_text(quest))
        println(io, "solved ", yes_no(record.solved))
        println(io, "crowned ", yes_no(record.crowned))
        println(io, "seconds ", record.seconds)
        println(io, "runs ", record.runs)
        println(io, "seconds_to_solve ", record.seconds_to_solve)
        println(io, "runs_to_solve ", record.runs_to_solve)
        println(io, "seconds_to_crown ", record.seconds_to_crown)
        println(io, "runs_to_crown ", record.runs_to_crown)
        text = String(take!(io))
        write(file, text * "check " * check_text(text) * "\n")
    catch
        println(Core.stdout, "Could not save what was done in \"$(quest.title)\".")
    end
    return nothing
end

function load_record(folder::String, campaign::Campaign, quest::Quest)
    file = isempty(folder) ? "" : record_file(folder, campaign, quest)
    isfile(file) || return QuestRecord()
    found = Dict{String,String}()
    try
        text = read(file, String)
        at = findlast("check ", text)
        at === nothing && return QuestRecord()
        body = text[1:(first(at) - 1)]
        strip(text[(last(at) + 1):end]) == check_text(body) || return QuestRecord()
        for line in eachline(IOBuffer(body))
            key, value = String.(split(line, ' '; limit=2, keepempty=true))[[1, end]]
            found[key] = value
        end
    catch
        println(Core.stdout, "Could not read what was done in \"$(quest.title)\".")
        return QuestRecord()
    end
    get(found, "puzzle", "") == quest_hash(quest) || return QuestRecord()
    number(key) = something(tryparse(Float64, get(found, key, "0")), 0.0)
    count(key) = something(tryparse(Int, get(found, key, "0")), 0)
    return QuestRecord(
        get(found, "solved", "") == "yes",
        get(found, "crowned", "") == "yes" && get(found, "bonus", "") == bonus_text(quest),
        number("seconds"),
        count("runs"),
        number("seconds_to_solve"),
        count("runs_to_solve"),
        number("seconds_to_crown"),
        count("runs_to_crown"),
    )
end

# Before each quest had its own file, one file listed the hashes of all quests solved, and others those
# crowned ("starred" in the oldest versions) and played.
const OLD_PROGRESS_FILES = ("solved", "crowned", "starred", "tried")

function read_old_hashes(file::String)
    isfile(file) || return String[]
    return String[String(first(split(line, ' '))) for line in eachline(file)]
end

"    move_old_progress!(folder, campaign, records)\n\nMoves progress kept the old way into the records, saves them, and removes the old files."
function move_old_progress!(folder::String, campaign::Campaign, records::Vector{QuestRecord})
    isempty(folder) && return nothing
    old = [joinpath(folder, name) for name in OLD_PROGRESS_FILES]
    any(isfile, old) || return nothing
    try
        solved, crowned, starred, tried = read_old_hashes.(old)
        for (quest, record) in zip(campaign.quests, records)
            hash = quest_hash(quest)
            hash in solved && (record.solved = true)
            if quest.bonus !== nothing
                bonus = bonus_hash(quest)
                (bonus in crowned || bonus in starred) && (record.crowned = true)
            end
            hash in tried && (record.runs = max(record.runs, 1))
            (record.solved || record.crowned || record.runs > 0) && save_record(folder, campaign, quest, record)
        end
        foreach(file -> rm(file; force=true), old)
    catch
        println(Core.stdout, "Could not move the progress kept the old way.")
    end
    return nothing
end
