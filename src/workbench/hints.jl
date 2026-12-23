# The seconds without input after which another hint may help more.
const HINT_PATIENCE = 10.0

function achieve!(workbench::Workbench, progress::Progress)
    workbench.idle = 0.0
    progress in workbench.progress && return nothing
    push!(workbench.progress, progress)
    workbench.skipped_hints = 0
    return nothing
end

"    hint(workbench)\n\nAdvice that the player has not followed yet, or after a while any advice. None once it is solved."
function hint(workbench::Workbench)
    is_solved(workbench) && return ""
    hints, skipped = workbench.puzzle.hints, workbench.skipped_hints
    open = Hint[hint for hint in hints if hint.until === nothing || !(hint.until in workbench.progress)]
    isempty(open) || return open[mod1(skipped + 1, length(open))].text
    # All were followed, so this only reminds a player who is stuck.
    return skipped == 0 || isempty(hints) ? "" : hints[mod1(skipped, length(hints))].text
end

# Who uses the mouse or watches the machine is not stuck.
function wait_for_hint!(workbench::Workbench, seconds::Real)
    is_busy = workbench.quiet == 0 || can_pause(workbench)
    workbench.idle = is_busy ? 0.0 : workbench.idle + seconds
    if workbench.idle >= HINT_PATIENCE
        workbench.idle = 0.0
        workbench.skipped_hints += 1
    end
    return nothing
end
