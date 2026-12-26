# Cut short with dots, so that a long name stays on its button.
function fitted_words(words::String, width::Real, size::Int)
    Raylib.text_width(words, size) <= width && return words
    while !isempty(words) && Raylib.text_width(words * "..", size) > width
        words = String(chop(words))
    end
    return words * ".."
end

function draw_player_button(game::Game, mouse::Point)
    area = player_button(game)
    draw_button(area, mouse)
    words = fitted_words("Player: " * game.player, area.width - 24, 20)
    Raylib.text(words, middle_of(area).x - Raylib.text_width(words, 20) / 2, middle_of(area).y - 9, 20, DARK)
    return nothing
end

"Everyone who plays, the one playing marked, and a row to add someone, where a new name is typed."
function draw_players(game::Game, mouse::Point)
    d, shown = game.players_dialog, players_board(game)
    names = player_names(game.root)
    draw_dialog(d, shown, player_rows(game), mouse)
    for (k, name) in enumerate(names)
        is_row_shown(d, shown, k) || continue
        row = players_row(game, k)
        if name == game.player_to_delete
            draw_card(row, RED)
            Raylib.rounded_box(row.x + 3, row.y + 3, row.width - 6, row.height - 6, CORNER - 3, CARD)
            sure, keep = confirm_delete_button(game, k), keep_player_button(game, k)
            Raylib.text(fitted_words("Delete " * name * "?", sure.x - row.x - 18, 20), row.x + 12, row.y + 10, 20, DARK)
            draw_text_button(sure, "Delete", mouse, PALE_RED)
            draw_text_button(keep, "Keep", mouse)
            continue
        end
        draw_button(row, mouse, INVENTORY_BOX)
        Raylib.text(fitted_words(name, row.width - 100, 20), row.x + 12, row.y + 10, 20, DARK)
        if name == game.player
            at = Point(row.x + row.width - 76, row.y + 20)
            Raylib.line(at, at + Point(6, 8), 4.0, GREEN)
            Raylib.line(at + Point(6, 8), at + Point(20, -10), 4.0, GREEN)
        end
        if can_delete(game, k)
            delete = delete_player_button(game, k)
            draw_button(delete, mouse, CARD)
            at = middle_of(delete)
            Raylib.line(at + Point(-6, -6), at + Point(6, 6), 3.0, RED)
            Raylib.line(at + Point(-6, 6), at + Point(6, -6), 3.0, RED)
        end
    end
    k = length(names) + 1
    is_row_shown(d, shown, k) || return nothing
    row = players_row(game, k)
    typed = game.new_name
    if typed === nothing
        draw_button(row, mouse, INVENTORY_BOX)
        Raylib.text("+ New player", row.x + 12, row.y + 10, 20, FAINT)
    else
        draw_card(row, SELECTION)
        Raylib.rounded_box(row.x + 3, row.y + 3, row.width - 6, row.height - 6, CORNER - 3, CARD)
        # A blinking line where the next letter goes.
        mark = isodd(floor(Int, 2time())) ? "" : "_"
        words = isempty(typed) ? "Name: " : typed
        Raylib.text(words * mark, row.x + 12, row.y + 10, 20, isempty(typed) ? FAINT : DARK)
    end
    return nothing
end
