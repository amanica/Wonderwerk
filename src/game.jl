"The whole game: choosing a quest, or playing one on a workbench."
mutable struct Game
    campaign::Campaign
    current::Int
    workbench::Union{Nothing,Workbench}
    done::Vector{Bool}
    # Whose bonus goal was met.
    crowns::Vector{Bool}
    # Which were played at least once.
    tried::Vector{Bool}
    # Width and height of the window.
    window::Point
    folder::String
    # Seconds since the quest on the workbench was solved.
    celebrated::Float64
    # How far the list of quests is scrolled down, in pixels.
    list_scroll::Float64
    # Where the mouse took the handle of the list's bar, and how far the list was scrolled then.
    list_grab::Union{Nothing,Tuple{Float64,Float64}}
    was_down::Bool
end

"    Game(campaign; folder)\n\nRemembers solved quests in `folder`, or not at all if that is empty."
function Game(campaign::Campaign=first(campaigns()); folder::String="")
    solved = read_solved(folder)
    done = Bool[quest_hash(quest) in solved for quest in campaign.quests]
    crowned = read_crowned(folder)
    crowns = Bool[quest.bonus !== nothing && bonus_hash(quest) in crowned for quest in campaign.quests]
    tried = Bool[quest_hash(quest) in read_tried(folder) for quest in campaign.quests]
    return Game(campaign, 0, nothing, done, crowns, tried, Point(USUAL_WIDTH, USUAL_HEIGHT), folder, 0.0, 0.0, nothing, false)
end

quest_card(index::Int) = Area(60, 84 + 48 * (index - 1), 700, 44)

"    quest_card(game, index)\n\nWhere the card of a quest is, with the list scrolled as it is."
function quest_card(game::Game, index::Int)
    card = quest_card(index)
    return Area(card.x, card.y - game.list_scroll, card.width, card.height)
end

"    scroll_quests!(game, by)\n\nScroll the list of quests down by `by` pixels, but not past its ends."
function scroll_quests!(game::Game, by::Real)
    game.list_scroll = clamp(game.list_scroll + by, 0.0, furthest_scroll(game))
    return nothing
end

# The last card stops a little above the line at the bottom.
function furthest_scroll(game::Game)
    last_card = quest_card(length(game.campaign.quests))
    return max(last_card.y + last_card.height + LIST_MARGIN - (game.window.y - HINT_HEIGHT), 0.0)
end

# Beside the cards, from the first one down to the line at the bottom.
function list_track(game::Game)
    first_card = quest_card(1)
    top = first_card.y
    return Area(first_card.x + first_card.width + 12, top, BAR_THICKNESS, game.window.y - HINT_HEIGHT - top)
end

const LIST_MARGIN = 8.0

"    list_bar(game)\n\nThe handle of the scroll bar beside the quest list, or nothing when all quests fit."
function list_bar(game::Game)
    furthest = furthest_scroll(game)
    furthest > 0 || return nothing
    track = list_track(game)
    whole = track.height + furthest
    return Area(track.x, track.y + game.list_scroll / whole * track.height, track.width, track.height^2 / whole)
end

"    point_at_list!(game, at, is_down)\n\nDrag the handle of the list's scroll bar, or click beside it to scroll a page."
function point_at_list!(game::Game, at::Point, is_down::Bool)
    is_pressed = is_down && !game.was_down
    game.was_down = is_down
    is_down || (game.list_grab = nothing; return nothing)
    bar = list_bar(game)
    bar === nothing && return nothing
    grab = game.list_grab
    if grab !== nothing
        mouse_y, scroll = grab
        whole = list_track(game).height + furthest_scroll(game)
        scroll_quests!(game, scroll + (at.y - mouse_y) * whole / list_track(game).height - game.list_scroll)
    elseif is_pressed && contains(bar, at)
        game.list_grab = (at.y, game.list_scroll)
    elseif is_pressed && contains(list_track(game), at)
        page = list_track(game).height
        scroll_quests!(game, at.y > bar.y ? page : -page)
    end
    return nothing
end

is_choosing(game::Game) = game.workbench === nothing
is_done(game::Game, index::Int) = game.done[index]

"Whether the player ever met the bonus goal of this quest."
has_crown(game::Game, index::Int) = game.crowns[index]

"Whether the quests page shows how hard a quest is: only once it has been played, so as not to put anyone off."
shows_difficulty(game::Game, index::Int) = game.tried[index] || game.done[index]

# Where on a quest card its crown is.
crown_area(card::Area) = Area(card.x + card.width - 88, card.y + 8, 28, 28)

"A quest opens once all before it are solved. A solved one stays open if an earlier one changes."
is_unlocked(game::Game, index::Int) = game.done[index] || all(game.done[1:(index - 1)])

# The quest whose card is at `at`, or nothing.
function card_at(game::Game, at::Point)
    # A card hidden under the line at the bottom cannot be clicked.
    at.y < game.window.y - HINT_HEIGHT || return nothing
    return findfirst(index -> contains(quest_card(game, index), at), eachindex(game.campaign.quests))
end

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
    # A taller window may show the whole list.
    scroll_quests!(game, 0)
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
    if is_running(workbench) && !game.tried[game.current]
        game.tried[game.current] = true
        save_tried(game.folder, workbench.quest)
    end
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
        is_on_crown = index !== nothing && contains(crown_area(quest_card(game, index)), at)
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
function is_newer_available(version::AbstractString, newest::AbstractString)
    words = split(version)
    found = strip(newest)
    (isempty(words) || isempty(found)) && return false
    return !startswith(found, first(words))
end

const DOWNLOAD_PAGE = "https://github.com/amanica/Wonderwerk/releases/tag/latest"
# GitHub's answer about the tag of the newest build names its commit.
const NEWEST_ANSWER = "https://api.github.com/repos/amanica/Wonderwerk/git/ref/tags/latest"
const ASKING_EVERY = 3600.0
const LAST_ASKED = Ref(-Inf)

# The commit in GitHub's answer about a tag: the first "sha" in it.
function newest_commit(answer::AbstractString)
    key = findfirst("\"sha\"", answer)
    key === nothing && return ""
    rest = answer[(last(key) + 1):end]
    start = findfirst(c -> c in "0123456789abcdef", rest)
    start === nothing && return ""
    found = rest[start:min(start + 39, lastindex(rest))]
    return length(found) == 40 && all(c -> c in "0123456789abcdef", found) ? found : ""
end

"    is_time_to_ask(last_asked, now)\n\nWhether to ask GitHub again: the first time, and then once an hour."
is_time_to_ask(last_asked::Real, now::Real) = now - last_asked >= ASKING_EVERY

"    ask_for_newer!()\n\nStart asking GitHub which build is the newest, when it is time to. Not without a version."
function ask_for_newer!()
    isempty(get(ENV, "WONDERWERK_VERSION", "")) && return nothing
    is_time_to_ask(LAST_ASKED[], time()) || return nothing
    LAST_ASKED[] = time()
    start_asking!(NEWEST_ANSWER)
    return nothing
end

"    fetch_newest()\n\nAsk GitHub which build is the newest, and wait for the answer."
function fetch_newest()
    start_asking!(NEWEST_ANSWER)
    started = time()
    while is_asking() && time() - started < ASKING_PATIENCE + 1
        keep_asking!()
        Libc.systemsleep(0.02)
    end
    return nothing
end

"""
    update_text(is_packaged)

What the quest list says when a newer build is there: the packaged game downloads it, the game from
source gets it by starting again.
"""
update_text(is_packaged::Bool) =
    is_packaged ? "New update landed! Click to download" : "New update landed! Restart to get it"

"    is_packaged()\n\nWhether this is the packaged game, which main.jl in packaging/ starts."
is_packaged() = get(ENV, "WONDERWERK_PACKAGED", "") == "yes"

"    has_newer_version()\n\nWhether GitHub has a newer build than this one."
has_newer_version() = is_newer_available(get(ENV, "WONDERWERK_VERSION", ""), NEWEST[])

"Where the version shows, at the right of the bottom line of the quest list."
update_area(game::Game) = Area(game.window.x - 470, game.window.y - HINT_HEIGHT, 470, HINT_HEIGHT)
