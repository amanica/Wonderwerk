"""
    log_folder(is_packaged)

Where to log what is played, so that a play-through can be read back and replayed: only from a checkout,
where puzzles are being made.
"""
log_folder(is_packaged::Bool) = is_packaged ? "" : joinpath(progress_folder(), "log")

"    log_file(folder, title)\n\nA file for each puzzle and day, named like the progress files, such as `20261223-the-gate.log`."
function log_file(folder::String, title::String)
    day = Libc.strftime("%Y%m%d", time())
    return joinpath(folder, day * "-" * slug(title) * ".log")
end

turn_size(::Ball) = Inf
turn_size(::Brick) = BRICK_TURN
turn_size(::Union{Ramp,Seesaw}) = TURN_STEP

part_length(ramp::Ramp) = ramp.length
part_length(::Union{Ball,Seesaw,Brick}) = nothing

# Parts can share a name, so the second of them is matched with the second of them, and so on.
function find_nth(parts::Vector{Named}, name::String, nth::Int)
    indices = findall(named -> named.name == name, parts)
    return nth <= length(indices) ? indices[nth] : nothing
end

nth_of_its_name(parts::Vector{Named}, index::Int) = count(named -> named.name == parts[index].name, parts[1:index])

function original_part(puzzle::Puzzle, name::String, nth::Int)
    index = find_nth(puzzle.movable, name, nth)
    index === nothing || return puzzle.movable[index].part
    index = find_nth(puzzle.inventory, name, nth)
    return puzzle.inventory[something(index, find(puzzle.inventory, name))].part
end

whole(at::Point) = "[$(round(Int, at.x)), $(round(Int, at.y))]"

"    changes(puzzle, before, after)\n\nWhat the player did to the parts placed `before` to get those placed `after`, an action a line."
function changes(puzzle::Puzzle, before::Vector{Named}, after::Vector{Named})
    lines = String[]
    for (k, named) in enumerate(after)
        nth = nth_of_its_name(after, k)
        index = find_nth(before, named.name, nth)
        part, was = named.part, index === nothing ? original_part(puzzle, named.name, nth) : before[index].part
        numbers(part) == numbers(was) && continue
        name = repr(named.name)
        index === nothing && push!(lines, "take $name to $(whole(middle(part)))")
        turns = round(Int, (was.angle - part.angle) / turn_size(part))
        turns == 0 || push!(lines, "turn $name $(turns > 0 ? "clockwise" : "anticlockwise") $(abs(turns))")
        part_length(part) == part_length(was) ||
            push!(lines, "resize $name to $(round(Int, part_length(part)))")
        index !== nothing && middle(part) != middle(was) && push!(lines, "move $name to $(whole(middle(part)))")
    end
    for k in eachindex(before)
        name = before[k].name
        find_nth(after, name, nth_of_its_name(before, k)) === nothing && push!(lines, "put back $(repr(name))")
    end
    return lines
end

"""
    whereabouts(machine)

Where each loose part of a run is, numbered by kind in the order the puzzle lists them, so that how a run
ended can be read back: `where ball 1 [100, 32], brick 1 [300, 26] turned 0, rubble 3`.
"""
function whereabouts(machine::Machine)
    parts = machine.parts
    found = ["ball $k $(whole(middle(ball)))" for (k, ball) in enumerate(parts.balls)]
    for (k, brick) in zip(machine.brick_numbers, parts.bricks)
        push!(found, "brick $k $(whole(middle(brick))) turned $(round(Int, rad2deg(brick.angle)))")
    end
    append!(found, ["balloon $k $(whole(middle(balloon)))" for (k, balloon) in enumerate(parts.balloons)])
    isempty(machine.rubble) || push!(found, "rubble $(length(machine.rubble))")
    return "where " * join(found, ", ")
end

# The packaged game has no checkout to log in; the check comes first so that trimming drops the rest.
function log_play!(game::Game, actions::Function)
    (IS_TRIMMED || isempty(game.log_folder)) && return nothing
    workbench = game.workbench
    workbench === nothing && return nothing
    lines = actions()
    isempty(lines) && return nothing
    when = Libc.strftime("%Y-%m-%dT%H:%M:%S", time())
    mkpath(game.log_folder)
    open(log_file(game.log_folder, workbench.puzzle.title), "a") do io
        foreach(action -> println(io, when, " ", action), lines)
    end
    return nothing
end

log_play!(game::Game, action::String) = log_play!(game, () -> [action])

"    log_changes!(game)\n\nLog what the player has done since the last time: runs started and reset, and parts changed."
function log_changes!(game::Game)
    (IS_TRIMMED || isempty(game.log_folder)) && return nothing
    workbench = game.workbench
    workbench === nothing && return nothing
    machine = workbench.machine
    if machine !== game.logged_run
        ended = game.logged_run
        log_play!(game, () -> machine === nothing ? ["reset", whereabouts(something(ended))] : ["play"])
        game.logged_run = machine
    end
    # A part that is held is still on its way.
    workbench.held === nothing || return nothing
    log_play!(game, () -> changes(workbench.puzzle, game.logged, workbench.placed))
    game.logged = copy.(workbench.placed)
    return nothing
end
