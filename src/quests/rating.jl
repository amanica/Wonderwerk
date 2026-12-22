# A rough guide to how hard a quest is, to keep a campaign in order. See docs/src/20-campaigns.md.

# How much each thing a player has to work out counts, and from how many on it counts in full.
const RATING_WEIGHTS = (changes=0.25, chain=0.2, precision=0.2, world=0.15, controls=0.1, choices=0.1)
const MOST_CHANGES = 6
const LONGEST_CHAIN = 8
const MOST_CHOICES = 10
# Times the area of the usual world.
const BIGGEST_WORLD = 5

# A quest this much easier than the one before is out of order; less is noise in the rating.
const ORDER_SLACK = 5.0

share(count, most) = min(count, most) / most

# The parts that move by themselves once the machine runs.
chain_length(layout::Layout) =
    length(layout.balls) + length(layout.seesaws) + length(layout.bricks) + length(layout.balloons)

"""
    difficulty(quest)

How hard `quest` is, from 0 to 100 percent: how many changes its simplest solution makes, how many parts
move by themselves, how precisely parts must be placed, how big its world is, how many controls there are
and how many parts the player can choose from.
"""
function difficulty(quest::Quest)
    fewest_changes = isempty(quest.solutions) ? 0 : minimum(length ∘ changes, quest.solutions)
    precision = (WIGGLE_ROOM - quest.wiggle_room) / WIGGLE_ROOM
    shares = (
        changes=share(fewest_changes, MOST_CHANGES),
        chain=share(chain_length(quest.fixed), LONGEST_CHAIN),
        precision=clamp(precision, 0, 1),
        world=share(area(quest.world) / area(USUAL_WORLD) - 1, BIGGEST_WORLD - 1),
        controls=share(length(quest.controls), length(instances(Control))),
        choices=share(length(quest.movable) + length(quest.inventory), MOST_CHOICES),
    )
    return 100 * sum(RATING_WEIGHTS[key] * shares[key] for key in keys(RATING_WEIGHTS))
end

area(size::Point) = size.x * size.y

const DIFFICULTY_WORDS = ("easy", "not too hard", "tricky", "hard", "super hard")

"    difficulty_words(percent)\n\nHow hard a quest rated `percent` is, in a word or two that give nothing away."
difficulty_words(percent::Real) =
    DIFFICULTY_WORDS[clamp(floor(Int, percent / (100 / length(DIFFICULTY_WORDS))) + 1, 1, length(DIFFICULTY_WORDS))]

"    out_of_order(campaign)\n\nThe quests of `campaign` that are clearly easier than the one before, in words."
function out_of_order(campaign::Campaign)
    found = String[]
    # A draft may not have its solutions yet.
    quests = filter(quest -> !quest.is_draft, campaign.quests)
    ratings = difficulty.(quests)
    for index in 2:length(ratings)
        before, now = quests[index - 1], quests[index]
        ratings[index] < ratings[index - 1] - ORDER_SLACK || continue
        push!(
            found,
            "\"$(now.title)\" ($(round(Int, ratings[index]))%) is easier than \"$(before.title)\" " *
            "($(round(Int, ratings[index - 1]))%) before it",
        )
    end
    return found
end
