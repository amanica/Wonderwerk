# What the player did in each puzzle is kept in a folder, with a hash of the puzzle as it was then.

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
# Upright props add nothing, so that puzzles made before props turned keep their records.
numbers(p::Prop) = p.angle == 0 ? (11.0, p.x, p.y, p.width, p.height) : (11.0, p.x, p.y, p.width, p.height, p.angle)
# A whole brick has the same numbers as before bricks could be shorter.
numbers(b::Brick) = ((b.is_wedge ? 12.0 : 6.0) + (1 - b.length / BRICK_WIDTH), b.x, b.y, b.angle)

mix_parts(hash::UInt64, parts) = foldl((h, part) -> mix(h, numbers(part)), parts; init=hash)

function mix_named(hash::UInt64, parts::Vector{Named})
    hash = mix(hash, Float64(length(parts)))
    for named in parts
        hash = mix(hash, numbers(named.part))
    end
    return hash
end

"    puzzle_hash(puzzle)\n\nChanges when the puzzle changes, but not when only its words do."
function puzzle_hash(puzzle::Puzzle)
    hash = mix(HASH_START, (puzzle.world.x, puzzle.world.y))
    fixed = puzzle.fixed
    hash = mix_parts(hash, fixed.floors)
    hash = mix_parts(hash, fixed.balls)
    hash = mix_parts(hash, fixed.ramps)
    hash = mix_parts(hash, fixed.seesaws)
    hash = mix_parts(hash, fixed.baskets)
    hash = mix_parts(hash, fixed.bricks)
    # Only when there are some, so that older puzzles keep their hash.
    for parts in (fixed.balloons, fixed.openings, fixed.spikes)
        isempty(parts) || (hash = mix_parts(hash, parts))
    end
    # A prop that is not solid is only to look at, like the words.
    solid = filter(prop -> prop.is_solid, fixed.props)
    isempty(solid) || (hash = mix_parts(hash, solid))
    hash = mix_named(hash, puzzle.movable)
    hash = mix_named(hash, puzzle.inventory)
    return string(hash; base=16, pad=16)
end

"    bonus_hash(puzzle)\n\nChanges with the puzzle and with the bonus goal, but not with its words."
function bonus_hash(puzzle::Puzzle)
    bonus = puzzle.bonus
    hash = parse(UInt64, puzzle_hash(puzzle); base=16)
    hash = mix(hash, Float64(min(bonus.most_parts, 1_000_000)))
    crown = something(bonus.crown, Point(-1, -1))
    hash = mix(hash, (crown.x, crown.y))
    # Bonus goals from before bricks counted keep their hash.
    bonus.broken_bricks > 0 && (hash = mix(hash, Float64(bonus.broken_bricks)))
    return string(hash; base=16, pad=16)
end

"""
What a player did in one puzzle, as it is now: a puzzle whose parts change starts afresh.
The runs and seconds it took to solve it, or to earn its crown, stay 0 until that happens.
"""
mutable struct PuzzleRecord
    solved::Bool
    crowned::Bool
    # How long the puzzle was open, and how often its machine was started.
    seconds::Float64
    runs::Int
    seconds_to_solve::Float64
    runs_to_solve::Int
    seconds_to_crown::Float64
    runs_to_crown::Int
end
PuzzleRecord() = PuzzleRecord(false, false, 0.0, 0, 0.0, 0, 0.0, 0)

# Lower-case letters and digits, with a dash wherever anything but an apostrophe was.
function slug(words::String)
    out = IOBuffer()
    gap, any_yet = false, false
    for c in lowercase(words)
        if c in ('\'', '’')
            continue
        elseif 'a' <= c <= 'z' || '0' <= c <= '9'
            gap && any_yet && write(out, '-')
            write(out, c)
            gap, any_yet = false, true
        else
            gap = true
        end
    end
    return String(take!(out))
end

"    record_file(folder, adventure, puzzle)\n\nWhere what the player did in `puzzle` is kept: one file per puzzle, named after it."
record_file(folder::String, adventure::Adventure, puzzle::Puzzle) =
    joinpath(folder, slug(adventure.title), slug(puzzle.title) * ".txt")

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
bonus_text(puzzle::Puzzle) = puzzle.bonus === nothing ? "none" : bonus_hash(puzzle)

# One "key value" per line, which a person can read too, and last a check of all the lines before it.
function save_record(folder::String, adventure::Adventure, puzzle::Puzzle, record::PuzzleRecord)
    isempty(folder) && return nothing
    file = record_file(folder, adventure, puzzle)
    try
        mkpath(dirname(file))
        io = IOBuffer()
        println(io, "title ", puzzle.title)
        println(io, "puzzle ", puzzle_hash(puzzle))
        println(io, "bonus ", bonus_text(puzzle))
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
        println(Core.stdout, "Could not save what was done in \"$(puzzle.title)\".")
    end
    return nothing
end

# A renamed puzzle, or one in a renamed adventure, keeps its progress: its file is found by the puzzle's hash.
remove_if_empty(folder::String) = isdir(folder) && isempty(readdir(folder)) && rm(folder)

# The layouts saved for a puzzle are kept beside its record, in a folder named like it.
saves_beside(record::String) = joinpath(dirname(record), "saves", splitext(basename(record))[1])

function move_saves(old_record::String, record::String)
    from, to = saves_beside(old_record), saves_beside(record)
    (isdir(from) && !ispath(to)) || return nothing
    mkpath(dirname(to))
    mv(from, to)
    return nothing
end

function find_renamed_record!(folder::String, file::String, puzzle::Puzzle)
    (isfile(file) || !isdir(folder)) && return nothing
    line = "puzzle " * puzzle_hash(puzzle)
    try
        for name in readdir(folder)
            old_folder = joinpath(folder, name)
            isdir(old_folder) || continue
            for old in readdir(old_folder; join=true)
                (endswith(old, ".txt") && line in split(read(old, String), '\n')) || continue
                mkpath(dirname(file))
                mv(old, file)
                move_saves(old, file)
                remove_if_empty(joinpath(old_folder, "saves"))
                remove_if_empty(old_folder)
                return nothing
            end
        end
    catch
        println(Core.stdout, "Could not look for what was done in \"$(puzzle.title)\" under another name.")
    end
    return nothing
end

function load_record(folder::String, adventure::Adventure, puzzle::Puzzle)
    file = isempty(folder) ? "" : record_file(folder, adventure, puzzle)
    isempty(file) || find_renamed_record!(folder, file, puzzle)
    isfile(file) || return PuzzleRecord()
    found = Dict{String,String}()
    try
        text = read(file, String)
        at = findlast("check ", text)
        at === nothing && return PuzzleRecord()
        body = text[1:(first(at) - 1)]
        strip(text[(last(at) + 1):end]) == check_text(body) || return PuzzleRecord()
        for line in eachline(IOBuffer(body))
            key, value = String.(split(line, ' '; limit=2, keepempty=true))[[1, end]]
            found[key] = value
        end
    catch
        println(Core.stdout, "Could not read what was done in \"$(puzzle.title)\".")
        return PuzzleRecord()
    end
    get(found, "puzzle", "") == puzzle_hash(puzzle) || return PuzzleRecord()
    number(key) = something(tryparse(Float64, get(found, key, "0")), 0.0)
    count(key) = something(tryparse(Int, get(found, key, "0")), 0)
    return PuzzleRecord(
        get(found, "solved", "") == "yes",
        get(found, "crowned", "") == "yes" && get(found, "bonus", "") == bonus_text(puzzle),
        number("seconds"),
        count("runs"),
        number("seconds_to_solve"),
        count("runs_to_solve"),
        number("seconds_to_crown"),
        count("runs_to_crown"),
    )
end

# Before each puzzle had its own file, one file listed the hashes of all puzzles solved, and others those
# crowned ("starred" in the oldest versions) and played.
const OLD_PROGRESS_FILES = ("solved", "crowned", "starred", "tried")

function read_old_hashes(file::String)
    isfile(file) || return String[]
    return String[String(first(split(line, ' '))) for line in eachline(file)]
end

"    move_old_progress!(folder, adventure, records)\n\nMoves progress kept the old way into the records, saves them, and removes the old files."
function move_old_progress!(folder::String, adventure::Adventure, records::Vector{PuzzleRecord})
    isempty(folder) && return nothing
    old = [joinpath(folder, name) for name in OLD_PROGRESS_FILES]
    any(isfile, old) || return nothing
    try
        solved, crowned, starred, tried = read_old_hashes.(old)
        for (puzzle, record) in zip(adventure.puzzles, records)
            hash = puzzle_hash(puzzle)
            hash in solved && (record.solved = true)
            if puzzle.bonus !== nothing
                bonus = bonus_hash(puzzle)
                (bonus in crowned || bonus in starred) && (record.crowned = true)
            end
            hash in tried && (record.runs = max(record.runs, 1))
            (record.solved || record.crowned || record.runs > 0) && save_record(folder, adventure, puzzle, record)
        end
        foreach(file -> rm(file; force=true), old)
    catch
        println(Core.stdout, "Could not move the progress kept the old way.")
    end
    return nothing
end
