# Several people can play on one computer, each with their own progress and saved layouts. The computer's
# user plays in the progress folder itself, so a game with one player looks as it always did.

"The name of the computer's user, who plays unless someone else is chosen."
function os_player()
    name = strip(get(ENV, "USER", get(ENV, "USERNAME", "")))
    return isempty(name) ? "Player" : uppercasefirst(String(name))
end

# A name of only letters that a slug leaves out still gets a folder of its own.
function player_slug(name::String)
    words = slug(name)
    return isempty(words) ? "player-" * check_text(name)[1:8] : words
end

is_os_player(name::String) = player_slug(name) == player_slug(os_player())

"    player_folder(root, name)\n\nWhere the progress of the player `name` is kept, under the progress folder `root`."
function player_folder(root::String, name::String)
    (isempty(root) || is_os_player(name)) && return root
    return joinpath(root, "players", player_slug(name))
end

chosen_file(root::String) = joinpath(root, "player.txt")
name_file(folder::String) = joinpath(folder, "name.txt")

"    chosen_player(root)\n\nWho played last, or the computer's user."
function chosen_player(root::String)
    isempty(root) && return os_player()
    file = chosen_file(root)
    name = isfile(file) ? strip(read(file, String)) : ""
    isempty(name) && return os_player()
    is_os_player(String(name)) && return os_player()
    return isfile(name_file(player_folder(root, String(name)))) ? String(name) : os_player()
end

"    player_names(root)\n\nEveryone who plays: the computer's user first, then the others by name."
function player_names(root::String)
    folder = joinpath(root, "players")
    others = String[]
    if !isempty(root) && isdir(folder)
        for entry in readdir(folder)
            file = name_file(joinpath(folder, entry))
            isfile(file) && push!(others, String(strip(read(file, String))))
        end
    end
    return [os_player(); sort(filter(name -> !is_os_player(name), others); by=lowercase)]
end

"    switch_player!(game, name)\n\nPlay as `name` from now on, a new player or one who played before."
function switch_player!(game::Game, name::AbstractString)
    name = String(strip(name))
    isempty(name) && return nothing
    root = game.root
    is_os_player(name) && (name = os_player())
    folder = player_folder(root, name)
    try
        if !isempty(root)
            folder == root || (mkpath(folder); write(name_file(folder), name))
            mkpath(root)
            write(chosen_file(root), name)
        end
    catch
        println(Core.stdout, "Could not keep who is playing.")
    end
    game.player, game.folder = name, folder
    game.records = PuzzleRecord[load_record(folder, game.adventure, puzzle) for puzzle in game.adventure.puzzles]
    move_old_progress!(folder, game.adventure, game.records)
    return nothing
end

"    delete_player!(game, name)\n\nForget `name` and all their progress; the computer's user is never deleted."
function delete_player!(game::Game, name::String)
    game.player_to_delete = nothing
    root = game.root
    (isempty(root) || is_os_player(name)) && return nothing
    try
        rm(player_folder(root, name); recursive=true, force=true)
    catch
        println(Core.stdout, "Could not delete the player.")
    end
    name == game.player && switch_player!(game, os_player())
    return nothing
end

"Where the puzzle list says who is playing: left of the help button."
function player_button(game::Game)
    help = help_button(game)
    return Area(help.x - 12 - PLAYER_BUTTON_WIDTH, help.y, PLAYER_BUTTON_WIDTH, help.height)
end
const PLAYER_BUTTON_WIDTH = 260.0

# Short enough to fit on the button.
const LONGEST_NAME = 16

players_dialog() = Dialog("Who is playing?", 360, DIALOG_TITLE + 8, 44, 1, 7)
players_board(game::Game) = Area(0, 0, game.window.x, game.window.y - HINT_HEIGHT)

# Everyone, and below them a row to add someone.
player_rows(game::Game) = length(player_names(game.root)) + 1
players_row(game::Game, index::Int) = dialog_row(game.players_dialog, players_board(game), index)
players_close(game::Game) = dialog_close(game.players_dialog, players_board(game))
players_card(game::Game) = dialog_area(game.players_dialog, players_board(game))
player_at(game::Game, at::Point) = row_at(game.players_dialog, players_board(game), player_rows(game), at)

# The computer's user has no delete button, since their progress is the progress folder itself.
function delete_player_button(game::Game, index::Int)
    row = players_row(game, index)
    return Area(row.x + row.width - 34, row.y + (row.height - 28) / 2, 28, 28)
end
keep_player_button(game::Game, index::Int) = (row = players_row(game, index); Area(row.x + row.width - 70, row.y + 4, 64, row.height - 8))
confirm_delete_button(game::Game, index::Int) = (keep = keep_player_button(game, index); Area(keep.x - 84, keep.y, 78, keep.height))
can_delete(game::Game, index::Int) = 1 < index <= length(player_names(game.root))

function open_players!(game::Game)
    game.is_choosing_player, game.new_name, game.player_to_delete = true, nothing, nothing
    return nothing
end

function close_players!(game::Game)
    game.is_choosing_player, game.new_name, game.player_to_delete = false, nothing, nothing
    release_dialog!(game.players_dialog)
    return nothing
end

"    press_players!(game, at)\n\nChoose, delete or add the player clicked; outside the list, close it."
function press_players!(game::Game, at::Point)
    d, shown = game.players_dialog, players_board(game)
    doomed = game.player_to_delete
    if contains(players_close(game), at) || !contains(players_card(game), at)
        close_players!(game)
    elseif is_on_dialog_title(d, shown, at)
        grab_dialog!(d, at)
    elseif doomed !== nothing
        index = findfirst(==(doomed), player_names(game.root))
        is_sure = index !== nothing && contains(confirm_delete_button(game, index), at)
        is_sure ? delete_player!(game, doomed) : (game.player_to_delete = nothing)
    else
        index = player_at(game, at)
        names = player_names(game.root)
        if index !== nothing && can_delete(game, index) && contains(delete_player_button(game, index), at)
            game.player_to_delete, game.new_name = names[index], nothing
        elseif index !== nothing && index <= length(names)
            switch_player!(game, names[index])
            close_players!(game)
        elseif index !== nothing
            game.new_name = ""
        end
    end
    return nothing
end

is_name_letter(c::Char) = isletter(c) || isdigit(c) || c in (' ', '-', '\'')

"    type_name!(game, text)\n\nAdd what was typed to the new player's name."
function type_name!(game::Game, text::AbstractString)
    name = game.new_name
    name === nothing && return nothing
    for c in text
        is_name_letter(c) && length(name) < LONGEST_NAME && (name *= c)
    end
    game.new_name = name
    return nothing
end

function erase_letter!(game::Game)
    name = game.new_name
    name === nothing || isempty(name) || (game.new_name = String(chop(name)))
    return nothing
end

"    finish_name!(game)\n\nPlay as the new player whose name was typed; without a name, stop typing."
function finish_name!(game::Game)
    name = strip(something(game.new_name, ""))
    if isempty(name)
        game.new_name = nothing
        return nothing
    end
    switch_player!(game, name)
    close_players!(game)
    return nothing
end

# ESC first stops deleting or typing a name, and only then closes the list.
function escape_players!(game::Game)
    if game.player_to_delete !== nothing
        game.player_to_delete = nothing
    elseif game.new_name !== nothing
        game.new_name = nothing
    else
        close_players!(game)
    end
    return nothing
end

function players_tip(game::Game, at::Point)
    tip = dialog_tip(game.players_dialog, players_board(game), player_rows(game), at)
    isempty(tip) || return tip
    index = player_at(game, at)
    index === nothing && return ""
    if game.player_to_delete !== nothing
        contains(confirm_delete_button(game, index), at) && return "Delete their progress and saved layouts for good"
        return ""
    end
    can_delete(game, index) && contains(delete_player_button(game, index), at) && return "Delete this player"
    index == player_rows(game) && game.new_name === nothing && return "Type the name, then ENTER"
    return ""
end
