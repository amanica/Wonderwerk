using Wonderwerk: is_helping, toggle_help!, escape!, help_button, HELP_BUTTON, help_rows, from_panel

function playing_game()
    game = Game(three_small_quests())
    Wonderwerk.open_quest!(game, 1)
    return game
end

on_help_button(game::Game) = from_panel(game.workbench, middle_of(HELP_BUTTON) - Wonderwerk.Point(0, game.workbench.view.panel_push))

function shouldOpenTheHelpWithItsButtonInAQuest()
    #given
    game = playing_game()

    #when
    click!(game, on_help_button(game))

    #then
    @test is_helping(game)
    return nothing
end

function shouldOpenTheHelpWithItsButtonOnTheQuestList()
    #given
    game = Game(three_small_quests())

    #when
    click!(game, middle_of(help_button(game)))

    #then
    @test is_helping(game)
    @test is_choosing(game)
    return nothing
end

# A click that closes the help does nothing else, so that it cannot change the level by surprise.
function shouldOnlyCloseTheHelpWhenClickedWhileItShows()
    #given
    game = Game(three_small_quests())
    toggle_help!(game)

    #when
    click!(game, middle_of(quest_card(1)))

    #then
    @test !is_helping(game)
    @test is_choosing(game)
    return nothing
end

function shouldCloseTheHelpBeforeTheQuestOnEscape()
    #given
    game = playing_game()
    toggle_help!(game)

    #when
    escape!(game)

    #then
    @test !is_helping(game)
    @test !is_choosing(game)
    return nothing
end

function shouldGoBackToTheQuestsOnEscapeWithoutHelp()
    #given
    game = playing_game()

    #when
    escape!(game)

    #then
    @test is_choosing(game)
    return nothing
end

function shouldToggleTheHelp()
    #given
    game = playing_game()

    #when
    toggle_help!(game)
    toggle_help!(game)

    #then
    @test !is_helping(game)
    return nothing
end

function shouldExplainEveryKeyInTheHelp()
    #given
    keys = join(first.(help_rows()), " ")

    #then
    for key in ("SPACE", "R", "BACKSPACE", "Q, E", "X", "N", "ESC", "H", "Ctrl")
        @test occursin(key, keys)
    end
    return nothing
end

function shouldNameTheHelpKeyInTheButtonsTooltip()
    #given
    game = playing_game()

    #then
    @test tooltip(game, on_help_button(game)) == "How to play (H)"
    @test tooltip(Game(three_small_quests()), middle_of(help_button(Game(three_small_quests())))) == "How to play (H)"
    return nothing
end

function help_tests()
    @testset "help" begin
        shouldOpenTheHelpWithItsButtonInAQuest()
        shouldOpenTheHelpWithItsButtonOnTheQuestList()
        shouldOnlyCloseTheHelpWhenClickedWhileItShows()
        shouldCloseTheHelpBeforeTheQuestOnEscape()
        shouldGoBackToTheQuestsOnEscapeWithoutHelp()
        shouldToggleTheHelp()
        shouldExplainEveryKeyInTheHelp()
        shouldNameTheHelpKeyInTheButtonsTooltip()
    end
    return nothing
end
