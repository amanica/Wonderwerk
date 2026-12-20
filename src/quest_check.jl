# Checks that a quest is fair. Solutions are carried out with the player's own actions.

const SOLVING_SECONDS = 12.0

"The least distance, in pixels, that every part of a solution may be off."
const WIGGLE_ROOM = 10
const WIDEST_WIGGLE = 40

find(parts::Vector{Named}, name::String) = findfirst(named -> named.name == name, parts)

# Returns whether the player can do this step.
function carry_out!(workbench::Workbench, step::Step)
    if step.kind == TAKE
        index = find(workbench.inventory, step.part)
        index === nothing && return false
        take!(workbench, index, step.to)
        release!(workbench)
        return workbench.placed != [] && last(workbench.placed).name == step.part
    end
    index = find(workbench.placed, step.part)
    index === nothing && return false
    named = workbench.placed[index]
    if step.kind == TURN
        turn!(workbench, named, step.turns)
        return named.part isa Ramp && step.turns != 0
    end
    grab!(workbench, middle(named.part))
    workbench.held === named || return false
    drag!(workbench, step.to)
    release!(workbench)
    return any(other -> other === named, workbench.placed)
end

carry_out!(workbench::Workbench, solution::Solution) =
    all(step -> carry_out!(workbench, step), solution.steps)

function solves!(workbench::Workbench)
    start!(workbench)
    advance!(workbench, SOLVING_SECONDS)
    return is_solved(workbench)
end

function solves_when_off(quest::Quest, solution::Solution, name::String, off::Point)
    workbench = Workbench(quest)
    carry_out!(workbench, solution) || return false
    part = workbench.placed[find(workbench.placed, name)].part
    place!(part, middle(part) + off)
    return solves!(workbench)
end

"""
    wiggle_room(quest, solution)

How many pixels each part of `solution` can be off, in any of eight directions, while it still
works. Parts are tried one at a time, in steps of 5 pixels.
"""
function wiggle_room(quest::Quest, solution::Solution)
    names = unique(step.part for step in solution.steps)
    for radius in 0:5:WIDEST_WIGGLE, name in names, eighth in 0:7
        off = radius * direction(eighth * pi / 4)
        solves_when_off(quest, solution, name, off) || return max(0, radius - 5)
    end
    return WIDEST_WIGGLE
end

changes(solution::Solution) = sort!(unique([(Int(s.kind), s.part) for s in solution.steps]))

"    problems(quest)\n\nEverything that makes `quest` unfair or unfinished, in words."
function problems(quest::Quest)
    found = String[]
    length(quest.solutions) >= 2 || push!(found, "it needs two solutions")
    allunique(changes.(quest.solutions)) ||
        push!(found, "solutions are alike: they do the same things to the same parts")
    solves!(Workbench(quest)) && push!(found, "it solves itself")
    for solution in quest.solutions
        workbench = Workbench(quest)
        if !carry_out!(workbench, solution)
            push!(found, "\"$(solution.title)\" cannot be reached by the player")
        elseif !solves!(workbench)
            push!(found, "\"$(solution.title)\" does not solve it")
        else
            room = wiggle_room(quest, solution)
            room >= WIGGLE_ROOM ||
                push!(found, "\"$(solution.title)\" has only $room pixels of wiggle room")
        end
    end
    return found
end
