# Checks that a puzzle is fair. Solutions are carried out with the player's own actions.

const SOLVING_SECONDS = 60.0
const LOOK_SECONDS = 0.25

"The least distance, in pixels, that every part of a solution may be off."
const WIDEST_WIGGLE = 40

function find(parts::Vector{Named}, name::String)
    index = findfirst(named -> named.name == name, parts)
    return index === nothing ? findfirst(named -> is_called(named, name), parts) : index
end

# Returns whether the player can do this step.
function carry_out!(workbench::Workbench, step::Step)
    if step.kind == TAKE
        index = find(workbench.inventory, step.part)
        index === nothing && return false
        take!(workbench, index, step.to)
        release!(workbench)
        return workbench.placed != [] && is_called(last(workbench.placed), step.part)
    end
    # The last one taken of that name, so that a step after taking it works on that one.
    index = findlast(named -> is_called(named, step.part), workbench.placed)
    index === nothing && return false
    named = workbench.placed[index]
    if step.kind == TURN
        step.turns == 0 && return false
        # One click at a time, as a player does; a click that has no effect is not possible.
        return all(_ -> turn!(workbench, named, sign(step.turns)), 1:abs(step.turns))
    end
    step.kind == RESIZE && return resize_right_end!(workbench, named, step.length)
    grab!(workbench, middle(named.part))
    workbench.held === named || return false
    # However small the step is, it is no tap.
    workbench.press = nothing
    drag!(workbench, step.to)
    release!(workbench)
    # Without room there it went back.
    is_there = distance(middle(named.part), step.to) <= LONGEST_SLIDE
    return is_there && any(other -> other === named, workbench.placed)
end

carry_out!(workbench::Workbench, solution::Solution) =
    all(step -> carry_out!(workbench, step), solution.steps)

function solves!(workbench::Workbench)
    start!(workbench)
    # Most runs take only a few seconds, so look often and stop early.
    for _ in 1:round(Int, SOLVING_SECONDS / LOOK_SECONDS)
        advance!(workbench, LOOK_SECONDS)
        is_solved(workbench) && return true
        is_finished(workbench) && return false
    end
    return false
end

function earns_bonus(puzzle::Puzzle, solution::Solution)
    workbench = Workbench(puzzle)
    return carry_out!(workbench, solution) && solves!(workbench) && has_earned_bonus(workbench)
end

function solves_when_off(puzzle::Puzzle, solution::Solution, name::String, off::Point)
    workbench = Workbench(puzzle)
    carry_out!(workbench, solution) || return false
    part = workbench.placed[find(workbench.placed, name)].part
    place!(part, middle(part) + off)
    slide_to_fit!(workbench, workbench.placed[find(workbench.placed, name)]) || return false
    return solves!(workbench)
end

"""
    wiggle_room(puzzle, solution; most)

How many pixels each part of `solution` can be off, in any of eight directions, while it still
works. Parts are tried one at a time, in steps of 5 pixels up to `most`, or of 1 pixel when `most` is less.
"""
function wiggle_room(puzzle::Puzzle, solution::Solution; most::Int=WIDEST_WIGGLE)
    names = unique(step.part for step in solution.steps)
    step = most >= 5 ? 5 : 1
    for radius in step:step:most, name in names, eighth in 0:7
        off = radius * direction(eighth * pi / 4)
        solves_when_off(puzzle, solution, name, off) || return radius - step
    end
    return most
end

changes(solution::Solution) = sort!(unique([(Int(s.kind), s.part) for s in solution.steps]))

"How far apart the same part has to end up for two solutions that change the same parts to differ."
const ALIKE_DISTANCE = 100

# Where each part is last put, by name.
last_places(solution::Solution) =
    Dict(step.part => step.to for step in solution.steps if step.kind in (MOVE, TAKE))

function are_alike(one::Solution, other::Solution)
    changes(one) == changes(other) || return false
    here, there = last_places(one), last_places(other)
    return all(name -> distance(here[name], there[name]) <= ALIKE_DISTANCE, keys(here))
end

has_alike(solutions::Vector{Solution}) =
    any(are_alike(solutions[i], solutions[j]) for i in eachindex(solutions) for j in 1:(i - 1))

# Whether the player has what it takes to do this.
can_achieve(::Puzzle, ::Nothing) = true
function can_achieve(puzzle::Puzzle, progress::Progress)
    progress == TURNED && return TURNING in puzzle.controls
    progress == TAKEN && return INVENTORY in puzzle.controls
    progress == RESIZED && return RESIZING in puzzle.controls
    progress == SPED_UP && return SPEEDING in puzzle.controls
    progress == ZOOMED && return ZOOMING in puzzle.controls
    return true
end

"    needed_wiggle_room(puzzle)\n\nHow far, in pixels, each part of a solution may be off and it still solves `puzzle`."
needed_wiggle_room(puzzle::Puzzle) = puzzle.wiggle_room

# Fixed balls and bricks move once the machine runs, so one that starts inside another part jumps out.
function starting_inside(puzzle::Puzzle)
    fixed = puzzle.fixed
    every = Part[
        fixed.floors; fixed.balls; fixed.ramps; fixed.seesaws; fixed.bricks; fixed.baskets; fixed.balloons;
        fixed.spikes; fixed.props
    ]
    others(part) = reduce(vcat, [outlines(other) for other in every if other !== part]; init=Outline[])
    loose = Movable[fixed.balls; fixed.bricks]
    return [part for part in loose if deepest_way_out(part, others(part)) !== nothing]
end

kind_name(part::Part) = lowercase(string(nameof(typeof(part))))

"    problems(puzzle)\n\nEverything that makes `puzzle` unfair or unfinished, in words."
function problems(puzzle::Puzzle)
    found = String[]
    background = puzzle.background
    isempty(background) || haskey(BACKGROUND_PICTURES, background) ||
        push!(found, "there is no background picture named \"$background\"")
    for prop in puzzle.fixed.props
        haskey(PROP_PICTURES, prop.picture) || push!(found, "there is no prop picture named \"$(prop.picture)\"")
    end
    length(puzzle.solutions) >= 2 || push!(found, "it needs two solutions")
    has_alike(puzzle.solutions) &&
        push!(found, "solutions are alike: they do the same things to the same parts, in about the same places")
    if puzzle.bonus !== nothing
        earned = Bool[earns_bonus(puzzle, solution) for solution in puzzle.solutions]
        any(earned) || push!(found, "no solution earns the bonus")
        all(earned) && push!(found, "every solution earns the bonus, so it is no challenge")
    end
    for hint in puzzle.hints
        can_achieve(puzzle, hint.until) ||
            push!(found, "the hint \"$(hint.text)\" is about a control that the player does not have")
    end
    at_start = Workbench(puzzle)
    for named in at_start.placed
        fits(at_start, named) || push!(found, "\"$(named.name)\" overlaps another part at the start")
    end
    for part in starting_inside(puzzle)
        at = "($(round(Int, part.x)), $(round(Int, part.y)))"
        push!(found, "the $(kind_name(part)) at $at starts inside another part")
    end
    solves!(Workbench(puzzle)) && push!(found, "it solves itself")
    for solution in puzzle.solutions
        workbench = Workbench(puzzle)
        if !carry_out!(workbench, solution)
            push!(found, "\"$(solution.title)\" cannot be reached by the player")
        elseif !solves!(workbench)
            push!(found, "\"$(solution.title)\" does not solve it")
        else
            needed = needed_wiggle_room(puzzle)
            room = wiggle_room(puzzle, solution; most=needed)
            room >= needed ||
                push!(found, "\"$(solution.title)\" has only $room pixels of wiggle room")
        end
    end
    return found
end
