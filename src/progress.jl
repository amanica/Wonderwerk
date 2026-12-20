# Which quests are solved is kept in a folder, by a hash of each quest.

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
    hash = mix_named(hash, quest.movable)
    hash = mix_named(hash, quest.inventory)
    return string(hash; base=16, pad=16)
end

solved_file(folder::String) = joinpath(folder, "solved")

"The hashes of the quests that were solved before. Each line has one, and the title for people."
function read_solved(folder::String)
    hashes = String[]
    isempty(folder) && return hashes
    try
        isfile(solved_file(folder)) || return hashes
        for line in eachline(solved_file(folder))
            push!(hashes, String(first(split(line, ' '))))
        end
    catch
        println(Core.stdout, "Could not read which quests are solved.")
    end
    return hashes
end

# The game goes on when this fails, for example because the disk is full.
function save_solved(folder::String, quest::Quest)
    isempty(folder) && return nothing
    try
        mkpath(folder)
        file = open(solved_file(folder), "a")
        write(file, string(quest_hash(quest), " ", quest.title, "\n"))
        close(file)
    catch
        println(Core.stdout, "Could not save that this quest is solved.")
    end
    return nothing
end
