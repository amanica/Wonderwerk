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

# Each line has a hash, and the title for people.
function read_hashes(folder::String, name::String)
    hashes = String[]
    isempty(folder) && return hashes
    try
        file = joinpath(folder, name)
        isfile(file) || return hashes
        for line in eachline(file)
            push!(hashes, String(first(split(line, ' '))))
        end
    catch
        println(Core.stdout, "Could not read which quests are $name.")
    end
    return hashes
end

# The game goes on when this fails, for example because the disk is full.
function save_hash(folder::String, name::String, hash::String, quest::Quest)
    isempty(folder) && return nothing
    try
        mkpath(folder)
        file = open(joinpath(folder, name), "a")
        write(file, string(hash, " ", quest.title, "\n"))
        close(file)
    catch
        println(Core.stdout, "Could not save that this quest is $name.")
    end
    return nothing
end

"The hashes of the quests that were solved before."
read_solved(folder::String) = read_hashes(folder, "solved")
save_solved(folder::String, quest::Quest) = save_hash(folder, "solved", quest_hash(quest), quest)

"The hashes of the quests that were played before, solved or not."
read_tried(folder::String) = read_hashes(folder, "tried")
save_tried(folder::String, quest::Quest) = save_hash(folder, "tried", quest_hash(quest), quest)

"The bonus hashes of the quests whose bonus goal was met before."
read_crowned(folder::String) = read_hashes(folder, "crowned")
save_crown(folder::String, quest::Quest) = save_hash(folder, "crowned", bonus_hash(quest), quest)
