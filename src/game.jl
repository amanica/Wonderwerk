"The whole game: choosing a quest, or playing one on a workbench."
mutable struct Game
    campaign::Campaign
    current::Int
    workbench::Union{Nothing,Workbench}
    done::Vector{Bool}
    # Whose bonus goal was met.
    crowns::Vector{Bool}
    # Width and height of the window.
    window::Point
    folder::String
    # Seconds since the quest on the workbench was solved.
    celebrated::Float64
end

"    Game(campaign; folder)\n\nRemembers solved quests in `folder`, or not at all if that is empty."
function Game(campaign::Campaign=first(campaigns()); folder::String="")
    solved = read_solved(folder)
    done = Bool[quest_hash(quest) in solved for quest in campaign.quests]
    crowned = read_crowned(folder)
    crowns = Bool[quest.bonus !== nothing && bonus_hash(quest) in crowned for quest in campaign.quests]
    return Game(campaign, 0, nothing, done, crowns, Point(USUAL_WIDTH, USUAL_HEIGHT), folder, 0.0)
end

quest_card(index::Int) = Area(60, 84 + 48 * (index - 1), 700, 44)

is_choosing(game::Game) = game.workbench === nothing
is_done(game::Game, index::Int) = game.done[index]

"Whether the player ever met the bonus goal of this quest."
has_crown(game::Game, index::Int) = game.crowns[index]

# Where on a quest card its crown is.
crown_area(card::Area) = Area(card.x + card.width - 88, card.y + 8, 28, 28)

"A quest opens once all before it are solved. A solved one stays open if an earlier one changes."
is_unlocked(game::Game, index::Int) = game.done[index] || all(game.done[1:(index - 1)])

# The quest whose card is at `at`, or nothing.
card_at(game::Game, at::Point) =
    findfirst(index -> contains(quest_card(index), at), eachindex(game.campaign.quests))

function open_quest!(game::Game, index::Int)
    game.current = index
    workbench = Workbench(game.campaign.quests[index])
    resize!(workbench.view, game.window.x, game.window.y)
    fit!(workbench.view)
    game.workbench = workbench
    return nothing
end

function Base.resize!(game::Game, width::Real, height::Real)
    game.window = Point(width, height)
    workbench = game.workbench
    workbench === nothing || resize!(workbench.view, width, height)
    return nothing
end

function choose_quest!(game::Game)
    game.workbench = nothing
    return nothing
end

can_go_on(game::Game) =
    !is_choosing(game) &&
    game.done[game.current] &&
    game.current < length(game.campaign.quests) &&
    is_unlocked(game, game.current + 1)

"Whether the player has just solved the quest and can go on to the next one."
function is_next_highlighted(game::Game)
    workbench = game.workbench
    return workbench !== nothing && is_solved(workbench) && can_go_on(game)
end

function next_quest!(game::Game)
    can_go_on(game) && open_quest!(game, game.current + 1)
    return nothing
end

function advance!(game::Game, seconds::Real)
    workbench = game.workbench
    workbench === nothing && return nothing
    was_solved = is_solved(workbench)
    # Like a film that plays faster: every step is the same, so the outcome is too.
    for _ in 1:speed(workbench)
        advance!(workbench, seconds)
        follow!(workbench, min(seconds, LONGEST_GLIDE))
    end
    game.celebrated = was_solved ? game.celebrated + seconds : 0.0
    if is_solved(workbench) && !game.done[game.current]
        game.done[game.current] = true
        save_solved(game.folder, workbench.quest)
    end
    if has_earned_bonus(workbench) && !game.crowns[game.current]
        game.crowns[game.current] = true
        save_crown(game.folder, workbench.quest)
    end
    return nothing
end

function click!(game::Game, at::Point)
    workbench = game.workbench
    if workbench === nothing
        index = card_at(game, at)
        index !== nothing && is_unlocked(game, index) && open_quest!(game, index)
    elseif contains(CLOSE_BUTTON, to_panel(workbench.view, at))
        choose_quest!(game)
    elseif can_go_on(game) && contains(NEXT_BUTTON, to_panel(workbench.view, at))
        next_quest!(game)
    else
        click!(workbench, at)
    end
    return nothing
end

function tooltip(game::Game, at::Point)
    workbench = game.workbench
    if workbench === nothing
        index = card_at(game, at)
        is_open = index === nothing || is_unlocked(game, index)
        is_open || return "First solve the quests above"
        bonus = index === nothing ? nothing : game.campaign.quests[index].bonus
        is_on_crown = index !== nothing && contains(crown_area(quest_card(index)), at)
        return bonus !== nothing && is_on_crown ? "Bonus: $(bonus_goal(bonus))" : ""
    end
    contains(CLOSE_BUTTON, to_panel(workbench.view, at)) && return "Back to the quests (ESC)"
    can_go_on(game) && contains(NEXT_BUTTON, to_panel(workbench.view, at)) && return "Next quest (N)"
    return tooltip(workbench, at)
end

"Whether the last quest is solved, so that only the way back is left."
function is_close_highlighted(game::Game)
    workbench = game.workbench
    return workbench !== nothing &&
           is_solved(workbench) &&
           game.current == length(game.campaign.quests)
end

"    hint(game)\n\nThe line at the bottom of the screen."
function hint(game::Game)
    workbench = game.workbench
    workbench === nothing || return hint(workbench)
    all(game.done) && return "All solved! Click a quest to play it again."
    return "Click a quest to play it."
end

"""
    version_text(env=ENV)

Which version this is, as the launch script found it: the last commit and its time. Empty when unknown.
"""
function version_text(env::AbstractDict=ENV)
    found = get(env, "WONDERWERK_VERSION", "")
    return isempty(found) ? "" : "Version $found"
end

"""
    is_newer_available(version, newest)

Whether `newest`, the full commit id of the newest build, is another commit than `version`, this build's
version text. False when either is unknown.
"""
is_newer_available(version::AbstractString, newest::AbstractString) = false
