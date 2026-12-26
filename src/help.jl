"In the panel, left of the button that goes back to the puzzles."
const HELP_BUTTON = Area(1042, 12, 28, 28)

"    help_button(game)\n\nWhere the help button is on the puzzle list: at the top right."
help_button(game::Game) = Area(game.window.x - 116, 34, 92, 36)

is_helping(game::Game) = game.is_helping

"    toggle_help!(game)\n\nShow the help over whatever is on the screen, or hide it."
function toggle_help!(game::Game)
    game.is_helping = !game.is_helping
    return nothing
end

"    escape!(game)\n\nClose the list of players or the help if it shows, or else go back to the puzzles."
function escape!(game::Game)
    game.is_choosing_player && return escape_players!(game)
    game.is_choosing_save && return close_saves!(game)
    if !IS_TRIMMED && game.editor !== nothing && game.editor.is_picking
        game.editor.is_picking = false
        return nothing
    end
    game.is_helping ? toggle_help!(game) : choose_puzzle!(game)
    return nothing
end

function is_on_help(game::Game, at::Point)
    workbench = game.workbench
    workbench === nothing && return contains(help_button(game), at)
    return contains(HELP_BUTTON, to_panel_top(workbench, at))
end

const HELP_INTRO = [
    "Each puzzle has a goal: mostly, get the ball into the basket.",
    "Put parts from the inventory into the level and move the ones with a green outline.",
    "Point at a part for its buttons. A faint crown is a bonus: touch it on the way.",
]

"    help_rows()\n\nThe keys and what they do, as the help shows them."
help_rows() = [
    "SPACE" => "play or pause",
    "double-click the background" => "play from the start",
    "R, or click the background" => "rewind, keeping your changes",
    "BACKSPACE" => "start the puzzle over",
    "Q, E" => "turn the part under the mouse",
    "X" => "put the part under the mouse back",
    "drag the end of a plank" => "make it longer or shorter",
    "wheel, arrow keys" => "scroll; with Shift, sideways",
    "Ctrl and wheel, Ctrl+0" => "zoom, show the whole level",
    "N" => "next puzzle",
    "Ctrl+S" => "save the layout; the folder button loads one",
    "ESC" => "back to the puzzles",
    "H, F1" => "this help; any click closes it",
]
