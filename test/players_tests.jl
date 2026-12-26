using Wonderwerk: os_player, player_names, switch_player!, player_button, players_row, type_name!

players_adventure() = Adventure("Test", [Puzzle("One", "G"; fixed=[Floor(6)]), Puzzle("Two", "G"; fixed=[Floor(6)])])

function shouldPlayAsTheComputersUserAtFirst()
    #given
    root = mktempdir()

    #when
    game = Game(players_adventure(); folder=root)

    #then
    @test game.player == os_player()
    @test !isempty(game.player)
    @test game.folder == root
    return nothing
end

function shouldKeepEachPlayersProgressApart()
    #given
    root = mktempdir()
    game = Game(players_adventure(); folder=root)
    game.records[1].solved = true
    Wonderwerk.save_record(game, 1)

    #when
    switch_player!(game, "Anna")

    #then
    @test game.player == "Anna"
    @test startswith(game.folder, joinpath(root, "players"))
    @test !game.records[1].solved

    #when
    switch_player!(game, os_player())

    #then
    @test game.folder == root
    @test game.records[1].solved
    return nothing
end

function shouldRememberWhoPlayedLast()
    #given
    root = mktempdir()
    switch_player!(Game(players_adventure(); folder=root), "Anna")

    #when
    game = Game(players_adventure(); folder=root)

    #then
    @test game.player == "Anna"
    return nothing
end

function shouldListTheComputersUserFirstAndTheOthersByName()
    #given
    root = mktempdir()
    game = Game(players_adventure(); folder=root)

    #when
    foreach(name -> switch_player!(game, name), ["Zoë", "Anna"])

    #then
    @test player_names(root) == [os_player(), "Anna", "Zoë"]
    return nothing
end

function shouldShowWhoIsPlayingBesideTheHelpButton()
    #given
    game = Game(players_adventure(); folder=mktempdir())

    #when
    button, help = player_button(game), Wonderwerk.help_button(game)

    #then
    @test button.y == help.y
    @test button.x + button.width < help.x
    @test Wonderwerk.tooltip(game, middle_of(button)) == "Change who is playing"
    return nothing
end

function shouldAddAPlayerByTypingTheirName()
    #given
    root = mktempdir()
    game = Game(players_adventure(); folder=root)
    click!(game, middle_of(player_button(game)))
    new_row = players_row(game, length(player_names(root)) + 1)

    #when
    click!(game, middle_of(new_row))
    type_name!(game, "Sipho")
    Wonderwerk.finish_name!(game)

    #then
    @test game.player == "Sipho"
    @test !game.is_choosing_player
    @test player_names(root) == [os_player(), "Sipho"]
    return nothing
end

function shouldSwitchToAPlayerClickedInTheList()
    #given
    root = mktempdir()
    game = Game(players_adventure(); folder=root)
    switch_player!(game, "Anna")
    click!(game, middle_of(player_button(game)))

    #when
    click!(game, middle_of(players_row(game, 1)))

    #then
    @test game.player == os_player()
    @test !game.is_choosing_player
    return nothing
end

function shouldNotStartAPlayerWithoutAName()
    #given
    root = mktempdir()
    game = Game(players_adventure(); folder=root)
    click!(game, middle_of(player_button(game)))
    click!(game, middle_of(players_row(game, 2)))

    #when
    type_name!(game, "   ")
    Wonderwerk.finish_name!(game)

    #then
    @test game.player == os_player()
    @test player_names(root) == [os_player()]
    return nothing
end

function players_list(names...)
    root = mktempdir()
    game = Game(players_adventure(); folder=root)
    foreach(name -> switch_player!(game, name), names)
    switch_player!(game, os_player())
    click!(game, middle_of(player_button(game)))
    return game, root
end

function shouldDeleteAPlayerOnlyOnceThatIsConfirmed()
    #given
    game, root = players_list("Anna", "Sipho")
    folder = Wonderwerk.player_folder(root, "Anna")

    #when
    click!(game, middle_of(Wonderwerk.delete_player_button(game, 2)))

    #then
    @test player_names(root) == [os_player(), "Anna", "Sipho"]
    @test Wonderwerk.players_tip(game, middle_of(Wonderwerk.confirm_delete_button(game, 2))) != ""

    #when
    click!(game, middle_of(Wonderwerk.confirm_delete_button(game, 2)))

    #then
    @test player_names(root) == [os_player(), "Sipho"]
    @test !isdir(folder)
    @test game.is_choosing_player
    return nothing
end

function shouldKeepAPlayerWhenTheDeletingIsCancelled()
    #given
    game, root = players_list("Anna")
    click!(game, middle_of(Wonderwerk.delete_player_button(game, 2)))

    #when
    click!(game, middle_of(Wonderwerk.keep_player_button(game, 2)))

    #then
    @test player_names(root) == [os_player(), "Anna"]
    @test game.player_to_delete === nothing
    @test game.is_choosing_player
    return nothing
end

function shouldPlayAsTheComputersUserOnceThePlayerPlayingIsDeleted()
    #given
    game, root = players_list("Anna")
    switch_player!(game, "Anna")

    #when
    Wonderwerk.delete_player!(game, "Anna")

    #then
    @test game.player == os_player()
    @test game.folder == root
    @test Game(players_adventure(); folder=root).player == os_player()
    return nothing
end

function shouldNotDeleteTheComputersUser()
    #given
    game, root = players_list("Anna")
    Wonderwerk.save_record(game, 1)

    #when
    click!(game, middle_of(Wonderwerk.delete_player_button(game, 1)))
    Wonderwerk.delete_player!(game, os_player())

    #then
    @test game.player_to_delete === nothing
    @test isdir(root)
    @test player_names(root) == [os_player(), "Anna"]
    return nothing
end

players_tests = [
    shouldPlayAsTheComputersUserAtFirst,
    shouldKeepEachPlayersProgressApart,
    shouldRememberWhoPlayedLast,
    shouldListTheComputersUserFirstAndTheOthersByName,
    shouldShowWhoIsPlayingBesideTheHelpButton,
    shouldAddAPlayerByTypingTheirName,
    shouldSwitchToAPlayerClickedInTheList,
    shouldNotStartAPlayerWithoutAName,
    shouldDeleteAPlayerOnlyOnceThatIsConfirmed,
    shouldKeepAPlayerWhenTheDeletingIsCancelled,
    shouldPlayAsTheComputersUserOnceThePlayerPlayingIsDeleted,
    shouldNotDeleteTheComputersUser,
]
