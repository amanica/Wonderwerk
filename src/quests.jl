"The parts a player can move."
const Movable = Union{Ball,Ramp,Seesaw}

"A movable part and the name by which a quest's solutions refer to it."
struct Named
    name::String
    part::Movable
end
Base.copy(n::Named) = Named(n.name, copy(n.part))

"What a player has done so far."
@enum Progress MOVED TURNED TAKEN STARTED RESET

"Advice that is shown until the player has done what it says."
struct Hint
    until::Progress
    text::String
end

@enum StepKind MOVE TURN TAKE

"One thing a player does to solve a quest. Positive `turns` are clockwise."
struct Step
    kind::StepKind
    part::String
    to::Point
    turns::Int
end
Step(kind::StepKind, part::String; to::Point=Point(0, 0), turns::Int=0) = Step(kind, part, to, turns)

struct Solution
    title::String
    steps::Vector{Step}
end

"One puzzle: a goal, fixed parts, parts to move and an inventory of parts to add."
struct Quest
    title::String
    goal::String
    fixed::Layout
    movable::Vector{Named}
    inventory::Vector{Named}
    hints::Vector{Hint}
    solutions::Vector{Solution}
end

function Quest(
    title, goal; fixed=Part[], movable=[], inventory=[], hints=Hint[], solutions=Solution[]
)
    named(pairs) = Named[Named(name, part) for (name, part) in pairs]
    return Quest(title, goal, Layout(fixed), named(movable), named(inventory), hints, solutions)
end

struct Campaign
    title::String
    quests::Vector{Quest}
end
