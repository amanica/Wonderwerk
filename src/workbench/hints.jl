# The seconds without input after which another hint may help more.
const HINT_PATIENCE = 10.0

function achieve!(workbench::Workbench, progress::Progress)
    progress in workbench.progress || push!(workbench.progress, progress)
    return nothing
end

"    hint(workbench)\n\nThe first advice that the player has not followed yet. None once the quest is solved."
function hint(workbench::Workbench)
    is_solved(workbench) && return ""
    for hint in workbench.quest.hints
        hint.until in workbench.progress || return hint.text
    end
    return ""
end
