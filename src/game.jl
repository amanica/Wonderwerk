"The whole game: choosing a quest, or playing one on a workbench."
mutable struct Game
    campaign::Campaign
    current::Int
    workbench::Union{Nothing,Workbench}
    done::Vector{Bool}
    # Width and height of the window.
    window::Point
end

function Game()
    campaign = first(campaigns())
    return Game(campaign, 0, nothing, fill(false, length(campaign.quests)), Point(USUAL_WIDTH, USUAL_HEIGHT))
end

quest_card(index::Int) = Area(60, 120 + 92 * (index - 1), 700, 76)

is_choosing(game::Game) = game.workbench === nothing
is_done(game::Game, index::Int) = game.done[index]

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
    !is_choosing(game) && game.done[game.current] && game.current < length(game.campaign.quests)

function next_quest!(game::Game)
    can_go_on(game) && open_quest!(game, game.current + 1)
    return nothing
end

function advance!(game::Game, seconds::Real)
    workbench = game.workbench
    workbench === nothing && return nothing
    advance!(workbench, seconds)
    is_solved(workbench) && (game.done[game.current] = true)
    return nothing
end

function click!(game::Game, at::Point)
    workbench = game.workbench
    if workbench === nothing
        for index in eachindex(game.campaign.quests)
            contains(quest_card(index), at) && return open_quest!(game, index)
        end
    elseif contains(QUESTS_BUTTON, to_panel(workbench.view, at))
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
    workbench === nothing && return ""
    contains(QUESTS_BUTTON, to_panel(workbench.view, at)) && return "Choose a quest (ESC)"
    can_go_on(game) && contains(NEXT_BUTTON, to_panel(workbench.view, at)) && return "Next quest (N)"
    return tooltip(workbench, at)
end
