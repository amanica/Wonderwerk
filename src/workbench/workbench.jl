"Where the player arranges parts, runs the machine and puts everything back."
mutable struct Workbench
    quest::Quest
    view::View
    placed::Vector{Named}
    inventory::Vector{Named}
    machine::Union{Nothing,Machine{ChipmunkWorld}}
    is_paused::Bool
    held::Union{Nothing,Named}
    grip::Point
    pointed::Union{Nothing,Named}
    progress::Vector{Progress}
end

Workbench(quest::Quest) = Workbench(
    quest,
    View(quest.world, USUAL_WIDTH, USUAL_HEIGHT),
    copy.(quest.movable),
    copy.(quest.inventory),
    nothing,
    false,
    nothing,
    Point(0, 0),
    nothing,
    Progress[],
)

# Without a quest, every part that can move may be moved.
Workbench(parts::AbstractVector{<:Part}) = Workbench(
    Quest(
        "",
        "";
        fixed=Part[p for p in parts if !(p isa Movable)],
        movable=["" => p for p in parts if p isa Movable],
    ),
)

inventory(workbench::Workbench) = workbench.inventory
is_running(workbench::Workbench) = workbench.machine !== nothing
is_paused(workbench::Workbench) = workbench.is_paused

"    visible_parts(workbench)\n\nThe moving parts while running, otherwise the parts as arranged. Fixed parts come first."
function visible_parts(workbench::Workbench)
    machine = workbench.machine
    machine === nothing || return machine.parts
    fixed = workbench.quest.fixed
    parts = Layout(
        fixed.floors, copy(fixed.balls), copy(fixed.ramps), copy(fixed.seesaws), fixed.baskets
    )
    for named in workbench.placed
        add!(parts, named.part)
    end
    return parts
end

add!(parts::Layout, ball::Ball) = push!(parts.balls, ball)
add!(parts::Layout, ramp::Ramp) = push!(parts.ramps, ramp)
add!(parts::Layout, seesaw::Seesaw) = push!(parts.seesaws, seesaw)
