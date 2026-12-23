# A rough guide to how hard a puzzle is, to keep an adventure in order. See docs/src/20-adventures.md.

# How much each thing a player has to work out counts, and from how many on it counts in full.
const RATING_WEIGHTS = (changes=0.25, chain=0.2, precision=0.2, world=0.15, controls=0.1, choices=0.1)
const MOST_CHANGES = 6
const LONGEST_CHAIN = 8
const MOST_CHOICES = 10
# Times the area of the usual world.
const BIGGEST_WORLD = 5

# A puzzle this much easier than the one before is out of order; less is noise in the rating.
const ORDER_SLACK = 5.0

share(count, most) = min(count, most) / most

# The parts that move by themselves once the machine runs.
chain_length(layout::Layout) =
    length(layout.balls) + length(layout.seesaws) + length(layout.bricks) + length(layout.balloons)

"""
    difficulty(puzzle)

How hard `puzzle` is, from 0 to 100 percent: how many changes its simplest solution makes, how many parts
move by themselves, how precisely parts must be placed, how big its world is, how many controls there are
and how many parts the player can choose from.
"""
function difficulty(puzzle::Puzzle)
    fewest_changes = isempty(puzzle.solutions) ? 0 : minimum(length ∘ changes, puzzle.solutions)
    precision = (WIGGLE_ROOM - puzzle.wiggle_room) / WIGGLE_ROOM
    shares = (
        changes=share(fewest_changes, MOST_CHANGES),
        chain=share(chain_length(puzzle.fixed), LONGEST_CHAIN),
        precision=clamp(precision, 0, 1),
        world=share(area(puzzle.world) / area(USUAL_WORLD) - 1, BIGGEST_WORLD - 1),
        controls=share(length(puzzle.controls), length(instances(Control))),
        choices=share(length(puzzle.movable) + length(puzzle.inventory), MOST_CHOICES),
    )
    return 100 * sum(RATING_WEIGHTS[key] * shares[key] for key in keys(RATING_WEIGHTS))
end

area(size::Point) = size.x * size.y

const DIFFICULTY_WORDS = ("easy", "not too hard", "tricky", "hard", "super hard")

"    difficulty_words(percent)\n\nHow hard a puzzle rated `percent` is, in a word or two that give nothing away."
difficulty_words(percent::Real) =
    DIFFICULTY_WORDS[clamp(floor(Int, percent / (100 / length(DIFFICULTY_WORDS))) + 1, 1, length(DIFFICULTY_WORDS))]

"    out_of_order(adventure)\n\nThe puzzles of `adventure` that are clearly easier than the one before, in words."
function out_of_order(adventure::Adventure)
    found = String[]
    # A draft may not have its solutions yet.
    puzzles = filter(puzzle -> !puzzle.is_draft, adventure.puzzles)
    ratings = difficulty.(puzzles)
    for index in 2:length(ratings)
        before, now = puzzles[index - 1], puzzles[index]
        ratings[index] < ratings[index - 1] - ORDER_SLACK || continue
        push!(
            found,
            "\"$(now.title)\" ($(round(Int, ratings[index]))%) is easier than \"$(before.title)\" " *
            "($(round(Int, ratings[index - 1]))%) before it",
        )
    end
    return found
end
