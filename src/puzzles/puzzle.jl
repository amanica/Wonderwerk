"The parts a player can move."
const Movable = Union{Ball,Ramp,Seesaw,Brick}

"A movable part and the name by which a puzzle's solutions refer to it."
struct Named
    name::String
    part::Movable
end
Base.copy(n::Named) = Named(n.name, copy(n.part))

"What a player has done so far."
@enum Progress MOVED TURNED TAKEN STARTED RESET ZOOMED RESIZED SELECTED SPED_UP

"Advice that is shown until the player has done what it says, or without `until` until the puzzle is solved."
struct Hint
    until::Union{Nothing,Progress}
    text::String
end

"What a player may do besides moving parts and playing, so that early puzzles can stay simple."
@enum Control TURNING INVENTORY RESIZING ZOOMING SPEEDING

@enum StepKind MOVE TURN TAKE RESIZE

"One thing a player does to solve a puzzle. Positive `turns` are clockwise. Resizing drags the right end."
struct Step
    kind::StepKind
    part::String
    to::Point
    turns::Int
    length::Float64
end
Step(kind::StepKind, part::String; to::Point=Point(0, 0), turns::Int=0, length::Real=0) =
    Step(kind, part, to, turns, length)

struct Solution
    title::String
    steps::Vector{Step}
end

"The width and height of a world, unless its puzzle says otherwise."
const USUAL_WORLD = Point(900, 600)

"""
An extra challenge, which earns a crown once the puzzle is solved. The player may place or change at most
`most_parts` parts, a ball has to touch the `crown`, if there is one (a brick instead if `is_for_bricks`;
`crown_size` makes it bigger), and at least `broken_bricks` bricks have to break.
"""
struct Bonus
    goal::String
    most_parts::Int
    crown::Union{Nothing,Point}
    broken_bricks::Int
    is_for_bricks::Bool
    crown_size::Float64
end
function Bonus(
    goal::String;
    most_parts::Int=typemax(Int),
    crown=nothing,
    broken_bricks::Int=0,
    is_for_bricks::Bool=false,
    crown_size::Real=CROWN_SIZE,
)
    return Bonus(goal, most_parts, crown, broken_bricks, is_for_bricks, crown_size)
end

bonus_crown(bonus::Bonus) = bonus.crown
bonus_crown(::Nothing) = nothing
is_crown_for_bricks(bonus::Bonus) = bonus.is_for_bricks
is_crown_for_bricks(::Nothing) = false
crown_size(bonus::Bonus) = bonus.crown_size
crown_size(::Nothing) = CROWN_SIZE
bonus_goal(bonus::Bonus) = bonus.goal
bonus_goal(::Nothing) = ""

"One puzzle: a goal, fixed parts, parts to move and an inventory of parts to add."
struct Puzzle
    title::String
    goal::String
    world::Point
    fixed::Layout
    movable::Vector{Named}
    inventory::Vector{Named}
    controls::Vector{Control}
    hints::Vector{Hint}
    solutions::Vector{Solution}
    bonus::Union{Nothing,Bonus}
    # How far, in pixels, each part of a solution may be off and it still solves the puzzle.
    wiggle_room::Int
    # Still being made: playable from a checkout, but neither checked for fairness nor packaged.
    is_draft::Bool
    # The name of a picture in pictures/backgrounds drawn behind the level, or empty for none.
    background::String
end

# Unless the adventure asks for more precision.
const WIGGLE_ROOM = 10

function Puzzle(
    title,
    goal;
    world=USUAL_WORLD,
    fixed=Part[],
    movable=[],
    inventory=[],
    controls=collect(instances(Control)),
    hints=Hint[],
    solutions=Solution[],
    bonus=nothing,
    wiggle_room=WIGGLE_ROOM,
    is_draft=false,
    background="",
)
    named(pairs) = Named[Named(name, part) for (name, part) in pairs]
    return Puzzle(
        title,
        goal,
        world,
        Layout(fixed),
        named(movable),
        named(inventory),
        controls,
        hints,
        solutions,
        bonus,
        wiggle_room,
        is_draft,
        background,
    )
end

struct Adventure
    title::String
    puzzles::Vector{Puzzle}
    # The folder its pictures are owned by, and the text of each puzzle, so that a saved layout keeps it.
    name::String
    texts::Vector{String}
end

Adventure(title::String, puzzles::Vector{Puzzle}) = Adventure(title, puzzles, "", fill("", length(puzzles)))
