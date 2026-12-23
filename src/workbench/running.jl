"    start!(workbench)\n\nRun the machine, or let it continue after a pause. Once everything has stopped, run it again."
function start!(workbench::Workbench)
    workbench.before_start_over = nothing
    release!(workbench)
    workbench.pointed = nothing
    workbench.selected = nothing
    workbench.is_paused = false
    workbench.quiet = LONG_QUIET
    workbench.mouse.has_started = workbench.mouse.is_down
    workbench.skipped_hints = 0
    workbench.to_scroll = Point(0, 0)
    is_finished(workbench) && (workbench.machine = nothing)
    is_running(workbench) ||
        (workbench.machine = with_crown(Machine(copy(visible_parts(workbench)), ChipmunkWorld()), workbench))
    achieve!(workbench, STARTED)
    return nothing
end

function pause!(workbench::Workbench)
    workbench.is_paused = is_running(workbench)
    return nothing
end

"    stop!(workbench)\n\nStop the machine and put everything back where it was arranged."
function stop!(workbench::Workbench)
    is_running(workbench) && achieve!(workbench, RESET)
    workbench.machine = nothing
    workbench.is_paused = false
    return nothing
end

# Comes before every change to a part.
function rewind!(workbench::Workbench)
    workbench.idle = 0.0
    is_running(workbench) && stop!(workbench)
    return nothing
end

"    start_over!(workbench)\n\nUndo all changes: every part goes back to where the puzzle has it."
function start_over!(workbench::Workbench)
    stop!(workbench)
    workbench.before_start_over = (workbench.placed, workbench.inventory)
    workbench.placed = copy.(workbench.puzzle.movable)
    workbench.inventory = copy.(workbench.puzzle.inventory)
    workbench.held = nothing
    workbench.press = nothing
    workbench.pointed = nothing
    workbench.selected = nothing
    workbench.stretch = nothing
    workbench.tool = NO_TOOL
    return nothing
end

"    rewind_or_undo!(workbench)\n\nRewind; right after starting over, bring back what was built before."
function rewind_or_undo!(workbench::Workbench)
    before, puzzle = workbench.before_start_over, workbench.puzzle
    workbench.before_start_over = nothing
    is_untouched = changed_parts(workbench) == 0 && length(workbench.inventory) == length(puzzle.inventory)
    if before === nothing || is_running(workbench) || !is_untouched
        stop!(workbench)
        return nothing
    end
    workbench.placed, workbench.inventory = before
    return nothing
end

"    broken_count(workbench)\n\nHow many bricks broke in this run; nothing until one does."
function broken_count(workbench::Workbench)
    machine = workbench.machine
    machine === nothing && return nothing
    broken = machine.bricks_at_start - length(machine.brick_numbers)
    return broken == 0 ? nothing : broken
end

"    broken_crown(workbench)\n\nWhether the crown beside the broken count is lit; nothing without a goal of breaking bricks."
function broken_crown(workbench::Workbench)
    bonus, machine = workbench.puzzle.bonus, workbench.machine
    (bonus === nothing || bonus.broken_bricks == 0) && return nothing
    return machine !== nothing && machine.broken_bricks >= bonus.broken_bricks
end

play_or_pause!(workbench::Workbench) =
    can_pause(workbench) ? pause!(workbench) : start!(workbench)

function advance!(workbench::Workbench, seconds::Real)
    machine = workbench.machine
    (machine === nothing || workbench.is_paused) && return nothing
    advance!(machine, seconds)
    # There is nothing left to point at.
    let_go(named) = named === nothing || is_broken(workbench, named) ? nothing : named
    workbench.pointed = let_go(workbench.pointed)
    workbench.selected = let_go(workbench.selected)
    return nothing
end

function is_solved(workbench::Workbench)
    machine = workbench.machine
    return machine !== nothing && is_solved(machine)
end

"    has_earned_bonus(workbench)\n\nWhether this run solved the puzzle and met its bonus goal too."
function has_earned_bonus(workbench::Workbench)
    bonus, machine = workbench.puzzle.bonus, workbench.machine
    (bonus === nothing || machine === nothing || !is_solved(machine)) && return false
    touched = bonus.crown === nothing || machine.has_touched_crown
    broke = machine.broken_bricks >= bonus.broken_bricks
    return touched && broke && changed_parts(workbench) <= bonus.most_parts
end

"""
    inventory_crown(workbench)

Whether the crown beside the inventory is lit: true while the player has used no more parts than the bonus
goal allows. Nothing when the goal does not count parts.
"""
function inventory_crown(workbench::Workbench)
    bonus = workbench.puzzle.bonus
    (bonus === nothing || bonus.most_parts == typemax(Int)) && return nothing
    return changed_parts(workbench) <= bonus.most_parts
end

function with_crown(machine::Machine, workbench::Workbench)
    machine.crown = bonus_crown(workbench.puzzle.bonus)
    machine.is_crown_for_bricks = is_crown_for_bricks(workbench.puzzle.bonus)
    machine.crown_size = crown_size(workbench.puzzle.bonus)
    return machine
end

# Parts from the inventory, and parts that are no longer as the puzzle has them.
function changed_parts(workbench::Workbench)
    original = workbench.puzzle.movable
    return count(workbench.placed) do named
        index = findfirst(other -> other.name == named.name, original)
        return index === nothing || numbers(original[index].part) != numbers(named.part)
    end
end

function take_sounds!(workbench::Workbench)
    machine = workbench.machine
    return machine === nothing ? Sound[] : take_sounds!(machine)
end
