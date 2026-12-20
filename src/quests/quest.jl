"The parts a player can move."
const Movable = Union{Ball,Ramp,Seesaw,Brick}

"A movable part and the name by which a quest's solutions refer to it."
struct Named
    name::String
    part::Movable
end
Base.copy(n::Named) = Named(n.name, copy(n.part))

"What a player has done so far."
@enum Progress MOVED TURNED TAKEN STARTED RESET ZOOMED RESIZED SELECTED SPED_UP

"Advice that is shown until the player has done what it says."
struct Hint
    until::Progress
    text::String
end

"What a player may do besides moving parts and playing, so that early quests can stay simple."
@enum Control TURNING INVENTORY RESIZING ZOOMING SPEEDING

@enum StepKind MOVE TURN TAKE RESIZE

"One thing a player does to solve a quest. Positive `turns` are clockwise. Resizing drags the right end."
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

"The width and height of a world, unless its quest says otherwise."
const USUAL_WORLD = Point(900, 600)

"One puzzle: a goal, fixed parts, parts to move and an inventory of parts to add."
struct Quest
    title::String
    goal::String
    world::Point
    fixed::Layout
    movable::Vector{Named}
    inventory::Vector{Named}
    controls::Vector{Control}
    hints::Vector{Hint}
    solutions::Vector{Solution}
end

function Quest(
    title,
    goal;
    world=USUAL_WORLD,
    fixed=Part[],
    movable=[],
    inventory=[],
    controls=collect(instances(Control)),
    hints=Hint[],
    solutions=Solution[],
)
    named(pairs) = Named[Named(name, part) for (name, part) in pairs]
    return Quest(
        title,
        goal,
        world,
        Layout(fixed),
        named(movable),
        named(inventory),
        controls,
        hints,
        solutions,
    )
end

struct Campaign
    title::String
    quests::Vector{Quest}
end
