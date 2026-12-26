# Beside the list of puzzles there is often room to spare. A level plays there by itself, as it is before
# the player changes anything, so it shows what the puzzle is like without how to solve it.

# How long each puzzle is shown, and how long it stands still first.
const PREVIEW_SECONDS = 7.0
const PREVIEW_START = 1.0
# How long each part of a saved layout takes to glide into place, and how many layouts are shown.
const GLIDE_SECONDS = 1.2
const PREVIEW_LAYOUTS = 3
# Less room than this is not worth a preview.
const LEAST_PREVIEW = Point(360, 300)
const PREVIEW_MARGIN = 32.0
# Room at the top of the preview for the title and the goal.
const PREVIEW_HEADER = 112.0

"    preview_area(game)\n\nThe room beside the list of puzzles, or nothing if there is too little."
function preview_area(game::Game)
    track = list_track(game)
    left = track.x + track.width + PREVIEW_MARGIN
    top = puzzle_card(1).y
    width = game.window.x - left - PREVIEW_MARGIN
    height = game.window.y - HINT_HEIGHT - PREVIEW_MARGIN / 2 - top
    (width >= LEAST_PREVIEW.x && height >= LEAST_PREVIEW.y) || return nothing
    return Area(left, top, width, height)
end

"    preview_picture(game)\n\nWhere in the preview the level is drawn, below its title and goal."
function preview_picture(game::Game)
    area = preview_area(game)
    area === nothing && return nothing
    inset = PREVIEW_MARGIN / 2
    return Area(area.x + inset, area.y + PREVIEW_HEADER, area.width - 2inset, area.height - PREVIEW_HEADER - inset)
end

"    point_at_preview!(game, at)\n\nWith the mouse at `at`, the preview shows the puzzle under it."
function point_at_preview!(game::Game, at::Point)
    index = at.y < puzzle_card(1).y ? nothing : card_at(game, at)
    game.preview.pointed = index !== nothing && can_preview(game, index) ? index : nothing
    return nothing
end

"    can_preview(game, index)\n\nOnly open puzzles are shown, and the first locked one as a taste of what comes next."
can_preview(game::Game, index::Int) =
    is_unlocked(game, index) || index == findfirst(k -> !is_unlocked(game, k), eachindex(game.adventure.puzzles))

# The puzzle to show after `index`, going round.
function next_to_preview(game::Game, index::Int)
    count = length(game.adventure.puzzles)
    for step in 1:count
        next = mod1(index + step, count)
        can_preview(game, next) && return next
    end
    return index
end

"    previewed_puzzle(game)\n\nThe puzzle that the preview shows."
previewed_puzzle(game::Game) = game.adventure.puzzles[game.preview.index]

"    preview_layouts(game, index)\n\nThe newest layouts the player saved for the puzzle as it is now, oldest first."
function preview_layouts(game::Game, index::Int)
    hash = puzzle_hash(game.adventure.puzzles[index])
    return reverse(first(filter(saved -> saved.hash == hash, saved_layouts(game, index)), PREVIEW_LAYOUTS))
end

# The game starts its preview somewhere new, not always at the first puzzle.
function random_preview(game::Game)
    shown = filter(index -> can_preview(game, index), eachindex(game.adventure.puzzles))
    return isempty(shown) ? 1 : rand(shown)
end

# The puzzle's own parts glide from where it has them, and the parts taken in from the shelf at the right.
function glides_into_place(puzzle::Puzzle, workbench::Workbench)
    glides = Glide[]
    for (k, named) in enumerate(workbench.placed)
        part = named.part
        to = Point(part.x, part.y)
        if k <= length(puzzle.movable)
            own = puzzle.movable[k].part
            from, from_angle = Point(own.x, own.y), own.angle
        else
            from, from_angle = Point(puzzle.world.x + 200, to.y), part.angle
        end
        (distance(from, to) < 0.5 && from_angle ≈ part.angle) && continue
        push!(glides, Glide(part, from, to, from_angle, part.angle))
    end
    return glides
end

# One part after another, each easing in and out.
function glide!(preview::Preview)
    for (k, glide) in enumerate(preview.glides)
        t = clamp(preview.seconds / GLIDE_SECONDS - (k - 1), 0.0, 1.0)
        eased = t * t * (3 - 2t)
        place!(glide.part, glide.from + eased * (glide.to - glide.from))
        glide.part.angle = glide.from_angle + eased * (glide.to_angle - glide.from_angle)
    end
    return nothing
end

gliding_seconds(preview::Preview) = length(preview.glides) * GLIDE_SECONDS

function show_in_preview!(game::Game, index::Int, picture::Area, layout::Int=0)
    preview = game.preview
    puzzle = game.adventure.puzzles[index]
    workbench = Workbench(puzzle)
    resize!(workbench.view, picture.width + PANEL_WIDTH, picture.height + HINT_HEIGHT)
    fit!(workbench.view)
    layout == 0 && (preview.layouts = preview_layouts(game, index))
    preview.glides = Glide[]
    if layout > 0
        arrange!(workbench, preview.layouts[layout].parts)
        preview.glides = glides_into_place(puzzle, workbench)
    end
    preview.index, preview.workbench, preview.seconds, preview.layout = index, workbench, 0.0, layout
    glide!(preview)
    return nothing
end

function advance_preview!(game::Game, seconds::Real)
    preview, picture = game.preview, preview_picture(game)
    if picture === nothing
        preview.workbench = nothing
        return nothing
    end
    count = length(game.adventure.puzzles)
    preview.index == 0 && (preview.index = random_preview(game))
    shown = clamp(something(preview.pointed, preview.index), 1, count)
    workbench = preview.workbench
    is_stale = workbench === nothing || workbench.puzzle !== game.adventure.puzzles[shown]
    (is_stale || shown != preview.index) && return show_in_preview!(game, shown, picture)
    view = workbench.view
    if board(view).width != picture.width || board(view).height != picture.height
        resize!(view, picture.width + PANEL_WIDTH, picture.height + HINT_HEIGHT)
    end
    preview.seconds += seconds
    gliding = gliding_seconds(preview)
    is_running(workbench) || glide!(preview)
    preview.seconds >= gliding + PREVIEW_START && !is_running(workbench) && start!(workbench)
    advance!(workbench, seconds)
    preview.seconds >= gliding + PREVIEW_SECONDS || return nothing
    preview.layout < length(preview.layouts) && return show_in_preview!(game, shown, picture, preview.layout + 1)
    # The puzzle under the mouse plays again.
    next = preview.pointed === nothing ? next_to_preview(game, shown) : shown
    show_in_preview!(game, next, picture)
    return nothing
end
