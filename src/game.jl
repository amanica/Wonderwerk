"The level that plays by itself beside the list of quests: one after another, or the one under the mouse."
mutable struct Preview
    index::Int
    workbench::Union{Nothing,Workbench}
    # Seconds since it began to show this quest.
    seconds::Float64
    pointed::Union{Nothing,Int}
end
Preview() = Preview(1, nothing, 0.0, nothing)

"The whole game: choosing a quest, or playing one on a workbench."
mutable struct Game
    campaign::Campaign
    current::Int
    workbench::Union{Nothing,Workbench}
    # What the player did in each quest.
    records::Vector{QuestRecord}
    # The machine of the last run that was counted.
    counted_run::Union{Nothing,Machine}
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
    # Where the quests are read again on the way back to them; empty to keep them as they are.
    quest_folder::String
    preview::Preview
    # Where what the player does is logged; empty not to log.
    log_folder::String
    # The parts and the run as they were last logged.
    logged::Vector{Named}
    logged_run::Union{Nothing,Machine}
    is_helping::Bool
end

"""
    Game(campaign; folder, quest_folder, log_folder)

Remembers what the player did in `folder`, or not at all if that is empty. Reads the quests again from
`quest_folder` whenever the player goes back to them, so that changes to the files show at once. Logs
what the player does in `log_folder`, unless that is empty.
"""
function Game(campaign::Campaign=first(campaigns()); folder::String="", quest_folder::String="", log_folder::String="")
    records = QuestRecord[load_record(folder, campaign, quest) for quest in campaign.quests]
    move_old_progress!(folder, campaign, records)
    return Game(
        campaign, 0, nothing, records, nothing, Point(USUAL_WIDTH, USUAL_HEIGHT), folder, 0.0, 0.0, nothing, false,
        quest_folder, Preview(), log_folder, Named[], nothing, false,
    )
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
is_done(game::Game, index::Int) = game.records[index].solved

"Whether the player ever met the bonus goal of this quest."
has_crown(game::Game, index::Int) = game.records[index].crowned

is_draft(game::Game, index::Int) = game.campaign.quests[index].is_draft

"Whether every quest of the campaign is solved, besides drafts."
is_campaign_solved(game::Game) = all(index -> is_draft(game, index) || is_done(game, index), eachindex(game.records))

"Whether the campaign has bonus goals, and all of them were met."
function is_campaign_crowned(game::Game)
    with_bonus = [
        index for (index, quest) in enumerate(game.campaign.quests) if quest.bonus !== nothing && !quest.is_draft
    ]
    return !isempty(with_bonus) && all(index -> has_crown(game, index), with_bonus)
end

"    quest_record(game, index)\n\nWhat the player did in a quest: whether it is solved, and how long and how many runs it took."
quest_record(game::Game, index::Int) = game.records[index]

save_record(game::Game, index::Int) =
    save_record(game.folder, game.campaign, game.campaign.quests[index], game.records[index])

"Whether the quests page shows how hard a quest is: only once it has been played, so as not to put anyone off."
shows_difficulty(game::Game, index::Int) = game.records[index].runs > 0 || is_done(game, index)

# Where on a quest card its crown is.
# The middle of the difficulty dial, the crown and the tick or padlock at the end of a card, evenly spaced.
icon_spot(card::Area, slot::Int) = Point(card.x + card.width - 40 - 36 * (3 - slot), card.y + card.height / 2)

# How near the middle of the difficulty dial the mouse has to be to ask about it.
const DIAL_REACH = 16

function crown_area(card::Area)
    at = icon_spot(card, 2)
    return Area(at.x - 14, at.y - 14, 28, 28)
end

"A quest opens once all before it are solved. A solved one stays open if an earlier one changes; a draft is always open, to try it out."
is_unlocked(game::Game, index::Int) =
    is_draft(game, index) || is_done(game, index) || all(i -> is_draft(game, i) || is_done(game, i), 1:(index - 1))

# The quest whose card is at `at`, or nothing.
function card_at(game::Game, at::Point)
    # A card hidden under the line at the bottom cannot be clicked.
    at.y < game.window.y - HINT_HEIGHT || return nothing
    return findfirst(index -> contains(quest_card(game, index), at), eachindex(game.campaign.quests))
end

function open_quest!(game::Game, index::Int)
    game.workbench === nothing || save_record(game, game.current)
    game.current = index
    workbench = Workbench(game.campaign.quests[index])
    resize!(workbench.view, game.window.x, game.window.y)
    fit!(workbench.view)
    game.workbench = workbench
    game.logged, game.logged_run = copy.(workbench.placed), nothing
    log_play!(game, "open")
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
    game.workbench === nothing || save_record(game, game.current)
    log_changes!(game)
    log_play!(game, "close")
    game.workbench = nothing
    read_quests_again!(game)
    return nothing
end

# A file that cannot be read leaves the quests as they were, so that it can be fixed while playing.
# Reading TOML cannot be trimmed, and the packaged game has no quest files to read anyway.
function read_quests_again!(game::Game)
    (IS_TRIMMED || isempty(game.quest_folder)) && return nothing
    campaign = try
        read_campaign(game.quest_folder)
    catch problem
        println("Could not read the quests again: ", sprint(showerror, problem))
        return nothing
    end
    kept = Dict(quest.title => record for (quest, record) in zip(game.campaign.quests, game.records))
    game.records = map(campaign.quests) do quest
        isempty(game.folder) || return load_record(game.folder, campaign, quest)
        return get(kept, quest.title, QuestRecord())
    end
    game.campaign = campaign
    scroll_quests!(game, 0)
    return nothing
end

"""
    start_over!(game)

Undo all changes to the quest on the workbench. From a checkout, read it again first, so that a change to
its file shows: found by its title, or else by its place in the list.
"""
function start_over!(game::Game)
    workbench = game.workbench
    workbench === nothing && return nothing
    if IS_TRIMMED || isempty(game.quest_folder)
        start_over!(workbench)
        return nothing
    end
    read_quests_again!(game)
    quests = game.campaign.quests
    index = something(findfirst(quest -> quest.title == workbench.quest.title, quests), game.current)
    open_quest!(game, min(index, length(quests)))
    return nothing
end

can_go_on(game::Game) =
    !is_choosing(game) &&
    is_done(game, game.current) &&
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
    workbench === nothing && return advance_preview!(game, seconds)
    log_changes!(game)
    record = game.records[game.current]
    record.seconds += seconds
    machine = workbench.machine
    if machine !== nothing && machine !== game.counted_run
        game.counted_run = machine
        record.runs += 1
        save_record(game, game.current)
    end
    was_solved = is_solved(workbench)
    # Like a film that plays faster: every step is the same, so the outcome is too.
    for _ in 1:speed(workbench)
        advance!(workbench, seconds)
        follow!(workbench, min(seconds, LONGEST_GLIDE))
    end
    game.celebrated = was_solved ? game.celebrated + seconds : 0.0
    is_solved(workbench) && !was_solved && log_play!(game, "solved")
    if is_solved(workbench) && !record.solved
        record.solved = true
        record.seconds_to_solve, record.runs_to_solve = record.seconds, record.runs
        save_record(game, game.current)
    end
    if has_earned_bonus(workbench) && !record.crowned
        record.crowned = true
        record.seconds_to_crown, record.runs_to_crown = record.seconds, record.runs
        save_record(game, game.current)
    end
    return nothing
end

function click!(game::Game, at::Point)
    workbench = game.workbench
    if game.is_helping || is_on_help(game, at)
        toggle_help!(game)
    elseif workbench === nothing
        index = card_at(game, at)
        index !== nothing && is_unlocked(game, index) && open_quest!(game, index)
    elseif is_on_close(workbench, at)
        choose_quest!(game)
    elseif can_go_on(game) && contains(NEXT_BUTTON, to_panel(workbench, at))
        next_quest!(game)
    elseif contains(START_OVER_BUTTON, to_panel(workbench, at))
        start_over!(game)
    else
        click!(workbench, at)
    end
    return nothing
end

function tooltip(game::Game, at::Point)
    game.is_helping && return ""
    is_on_help(game, at) && return "How to play (H)"
    workbench = game.workbench
    if workbench === nothing
        index = card_at(game, at)
        is_open = index === nothing || is_unlocked(game, index)
        is_open || return "First solve the quests above"
        index === nothing && return ""
        quest, card = game.campaign.quests[index], quest_card(game, index)
        is_on_dial = !quest.is_draft && shows_difficulty(game, index) && distance(at, icon_spot(card, 1)) < DIAL_REACH
        is_on_dial && return "How hard this quest is: $(difficulty_words(difficulty(quest)))"
        is_on_crown = contains(crown_area(card), at)
        return quest.bonus !== nothing && is_on_crown ? "Bonus: $(bonus_goal(quest.bonus))" : ""
    end
    is_on_close(workbench, at) && return "Back to the quests (ESC)"
    can_go_on(game) && contains(NEXT_BUTTON, to_panel(workbench, at)) && return "Next quest (N)"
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
    is_campaign_solved(game) && return "All solved! Click a quest to play it again."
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
