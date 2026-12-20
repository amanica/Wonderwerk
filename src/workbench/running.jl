"    start!(workbench)\n\nRun the machine, or let it continue after a pause. Once everything has stopped, run it again."
function start!(workbench::Workbench)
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
        (workbench.machine = Machine(copy(visible_parts(workbench)), ChipmunkWorld()))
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

"    start_over!(workbench)\n\nUndo all changes: every part goes back to where the quest has it."
function start_over!(workbench::Workbench)
    stop!(workbench)
    workbench.placed = copy.(workbench.quest.movable)
    workbench.inventory = copy.(workbench.quest.inventory)
    workbench.held = nothing
    workbench.press = nothing
    workbench.pointed = nothing
    workbench.selected = nothing
    workbench.stretch = nothing
    workbench.skipped_boxes = 0
    workbench.tool = NO_TOOL
    return nothing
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

function take_sounds!(workbench::Workbench)
    machine = workbench.machine
    return machine === nothing ? Sound[] : take_sounds!(machine)
end
