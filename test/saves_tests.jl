# Layouts are saved in a folder that each test makes for itself.

saving_puzzle() = small_puzzle(; inventory=["ramp" => Ramp(0, 0, 0, 100)])

function saving_game(puzzle=saving_puzzle(); folder=mktempdir())
    game = Game(Adventure("Test", [puzzle]); folder)
    Wonderwerk.open_puzzle!(game, 1)
    return game
end

function place_ramp!(game, at)
    take!(game.workbench, 1, at)
    release!(game.workbench)
    turn!(game.workbench, last(game.workbench.placed), 2)
    return last(game.workbench.placed).part
end

# A puzzle in a folder, so that its text can be kept with what is saved.
function puzzle_folder(ball_x)
    folder = joinpath(mktempdir(), "saved")
    mkpath(folder)
    write(joinpath(folder, "adventure.toml"), "title = \"Saved\"\n")
    write(joinpath(folder, "01-saved.toml"), """
        title = "Saved"
        goal = "G"
        controls = ["inventory", "turning"]

        [[fixed]]
        kind = "floor"
        height = 6

        [[fixed]]
        kind = "ball"
        at = [$ball_x, 300]
        radius = 18

        [[fixed]]
        kind = "basket"
        at = [100, 12]
        width = 110
        height = 70

        [[inventory]]
        name = "ramp"
        kind = "ramp"
        length = 100
        """)
    return folder
end

function shouldSaveTheLayoutAndLoadItAgain()
    #given
    game = saving_game()
    placed = copy(place_ramp!(game, Point(500, 200)))

    #when
    Wonderwerk.save_layout!(game)
    Wonderwerk.start_over!(game)
    Wonderwerk.load_layout!(game, only(Wonderwerk.saved_layouts(game)))

    #then
    ramp = only(game.workbench.placed).part
    @test (ramp.x, ramp.y, ramp.angle, ramp.length) == (placed.x, placed.y, placed.angle, placed.length)
    @test isempty(game.workbench.inventory)
    return nothing
end

function shouldSaveASolveByItself()
    #given
    game = saving_game()
    place_ramp!(game, Point(500, 200))

    #when
    start!(game.workbench)
    advance!(game, 4.0)

    #then
    saved = only(Wonderwerk.saved_layouts(game))
    @test saved.is_solved
    @test length(saved.parts) == 1
    return nothing
end

function shouldNotSaveTheSameSolveTwice()
    #given
    game = saving_game()
    start!(game.workbench)
    advance!(game, 4.0)

    #when
    Wonderwerk.rewind!(game.workbench)
    start!(game.workbench)
    advance!(game, 4.0)

    #then
    @test length(Wonderwerk.saved_layouts(game)) == 1
    return nothing
end

function shouldSaveNothingWithoutAFolder()
    #given
    game = saving_game(; folder="")

    #when
    Wonderwerk.save_layout!(game)

    #then
    @test isempty(Wonderwerk.saved_layouts(game))
    return nothing
end

function shouldListTheNewestSaveFirst()
    #given
    game = saving_game()
    Wonderwerk.save_layout!(game)
    place_ramp!(game, Point(500, 200))

    #when
    Wonderwerk.save_layout!(game)

    #then
    @test [length(saved.parts) for saved in Wonderwerk.saved_layouts(game)] == [1, 0]
    return nothing
end

function shouldOpenTheLevelAsItWasWhenItHasChangedSince()
    #given
    progress, folder = mktempdir(), puzzle_folder(100)
    game = Game(Wonderwerk.read_adventure(folder); folder=progress)
    Wonderwerk.open_puzzle!(game, 1)
    place_ramp!(game, Point(500, 200))
    Wonderwerk.save_layout!(game)
    changed = puzzle_folder(500)
    game = Game(Wonderwerk.read_adventure(changed); folder=progress)
    Wonderwerk.open_puzzle!(game, 1)

    #when
    Wonderwerk.load_layout!(game, only(Wonderwerk.saved_layouts(game)))
    start!(game.workbench)
    advance!(game, 4.0)

    #then
    @test only(game.workbench.puzzle.fixed.balls).x == 100
    @test only(game.workbench.placed).part.x == 500
    @test is_solved(game.workbench)
    @test !Wonderwerk.puzzle_record(game, 1).solved
    return nothing
end

function shouldLoadASaveFromTheListAndClose()
    #given
    game = saving_game()
    place_ramp!(game, Point(500, 200))
    Wonderwerk.save_layout!(game)
    Wonderwerk.start_over!(game)

    #when
    Wonderwerk.open_saves!(game)
    was_open = game.is_choosing_save
    click!(game, middle_of(Wonderwerk.save_row(game, 1)))

    #then
    @test was_open && !game.is_choosing_save
    @test only(game.workbench.placed).part.x == 500
    return nothing
end

function shouldSaveFromTheListAndCloseItWithItsButton()
    #given
    game = saving_game()
    Wonderwerk.open_saves!(game)
    close = middle_of(Wonderwerk.saves_close(game))

    #when
    click!(game, middle_of(Wonderwerk.save_now_button(game)))
    saved = length(Wonderwerk.saved_layouts(game))
    tip = tooltip(game, close)
    click!(game, close)

    #then
    @test saved == 1
    @test tip == "Close (ESC)"
    @test !game.is_choosing_save
    return nothing
end

function shouldDeleteASave()
    #given
    game = saving_game()
    Wonderwerk.save_layout!(game)
    Wonderwerk.open_saves!(game)

    #when
    click!(game, middle_of(Wonderwerk.delete_save_button(game, 1)))

    #then
    @test isempty(Wonderwerk.saved_layouts(game))
    @test game.is_choosing_save
    return nothing
end

function shouldSaveWithTheSaveButtonAndSaySo()
    #given
    game = saving_game()
    button = middle_of(Wonderwerk.SAVE_NOW_BUTTON)
    before = tooltip(game, button)

    #when
    click!(game, button)

    #then
    @test length(Wonderwerk.saved_layouts(game)) == 1
    @test before == "Save this layout (Ctrl+S)"
    @test tooltip(game, button) == "Saved"
    @test !game.is_choosing_save
    return nothing
end

function shouldOpenTheListWithTheLoadButton()
    #given
    game = saving_game()

    #when
    click!(game, middle_of(Wonderwerk.SAVES_BUTTON))

    #then
    @test game.is_choosing_save
    return nothing
end

function shouldMoveTheListByItsTitle()
    #given
    game = saving_game()
    Wonderwerk.open_saves!(game)
    card = Wonderwerk.saves_card(game)
    title = Point(card.x + 60, card.y + 16)

    #when
    click!(game, title)
    Wonderwerk.drag_saves!(game, title + Point(-50, 20))
    Wonderwerk.release_saves!(game)

    #then
    moved = Wonderwerk.saves_card(game)
    @test (moved.x, moved.y) == (card.x - 50, card.y + 20)
    @test game.is_choosing_save
    return nothing
end

function shouldKeepTheMovedListOnTheBoard()
    #given
    game = saving_game()
    Wonderwerk.open_saves!(game)
    card = Wonderwerk.saves_card(game)
    title = Point(card.x + 60, card.y + 16)
    click!(game, title)

    #when
    Wonderwerk.drag_saves!(game, title + Point(-5000, -5000))

    #then
    @test (Wonderwerk.saves_card(game).x, Wonderwerk.saves_card(game).y) == (0, 0)
    return nothing
end

function shouldShowTheLayoutUnderTheMouseOnTheBoard()
    #given
    game = saving_game()
    place_ramp!(game, Point(500, 200))
    Wonderwerk.save_layout!(game)
    Wonderwerk.start_over!(game)
    Wonderwerk.open_saves!(game)

    #when
    Wonderwerk.show_save!(game, middle_of(Wonderwerk.save_row(game, 1)))
    over_row = game.save_preview
    Wonderwerk.show_save!(game, Point(5, 5))

    #then
    @test only(over_row.placed).part.x == 500
    @test isempty(game.workbench.placed)
    @test game.save_preview === nothing
    return nothing
end

function solve_again!(game, ramp_x)
    Wonderwerk.rewind!(game.workbench)
    Wonderwerk.place!(only(game.workbench.placed).part, Point(ramp_x, 200))
    start!(game.workbench)
    advance!(game, 4.0)
    return nothing
end

function shouldSaveEveryDifferentSolveByItself()
    #given
    game = saving_game()
    place_ramp!(game, Point(500, 200))
    start!(game.workbench)
    advance!(game, 4.0)

    #when
    solve_again!(game, 600)

    #then
    kept = Wonderwerk.saved_layouts(game)
    @test [(only(s.parts).x, s.is_auto, s.is_solved) for s in kept] == [(600, true, true), (500, true, true)]
    return nothing
end

function shouldKeepWhatThePlayerSavedWhenSolvedAgain()
    #given
    game = saving_game()
    place_ramp!(game, Point(500, 200))
    Wonderwerk.save_now!(game)
    start!(game.workbench)
    advance!(game, 4.0)

    #when
    solve_again!(game, 600)

    #then
    kept = Wonderwerk.saved_layouts(game)
    @test [(only(s.parts).x, s.is_auto, s.is_solved) for s in kept] == [(600, true, true), (500, false, true)]
    return nothing
end

function shouldFlashTheSaveButtonWhenASolveSavesItself()
    #given
    game = saving_game()
    place_ramp!(game, Point(500, 200))

    #when
    start!(game.workbench)
    advance!(game, 4.0)
    flashing = game.just_saved > 0
    advance!(game, 3.0)

    #then
    @test flashing
    @test game.just_saved == 0
    return nothing
end

function shouldFlashTheLoadButtonWhenALayoutLoads()
    #given
    game = saving_game()
    Wonderwerk.save_layout!(game)
    Wonderwerk.open_saves!(game)

    #when
    click!(game, middle_of(Wonderwerk.save_row(game, 1)))

    #then
    @test game.just_loaded > 0
    return nothing
end

function shouldBlinkAFewTimesAndStop()
    #given
    elapsed = [0.0, 0.1, 0.35, 0.55, 0.85]
    left = [Wonderwerk.FLASH_SECONDS .- elapsed; 0.0]

    #when
    lit = Wonderwerk.is_lit_flash.(left)

    #then
    @test lit == [true, true, false, true, false, false]
    return nothing
end

function shouldSoundLikeADiskDriveWhenSavingOrLoading()
    #given
    game = saving_game()

    #when
    Wonderwerk.save_now!(game)
    saving = take_sounds!(game)
    Wonderwerk.load_layout!(game, only(Wonderwerk.saved_layouts(game)))
    loading = take_sounds!(game)

    #then
    @test saving == loading == [DISK]
    @test isempty(take_sounds!(game))
    return nothing
end

function shouldSoundTheDiskDriveWhenSavingFromTheList()
    #given
    game = saving_game()
    Wonderwerk.open_saves!(game)

    #when
    click!(game, middle_of(Wonderwerk.save_now_button(game)))

    #then
    @test take_sounds!(game) == [DISK]
    return nothing
end

function shouldSoundTheDiskDriveWhenASolveSavesItself()
    #given
    game = saving_game()
    place_ramp!(game, Point(500, 200))

    #when
    start!(game.workbench)
    advance!(game, 4.0)

    #then
    @test length(Wonderwerk.saved_layouts(game)) == 1
    @test take_sounds!(game) == [DISK]
    return nothing
end

function saves_tests()
    @testset "saves" begin
        shouldSoundLikeADiskDriveWhenSavingOrLoading()
        shouldSoundTheDiskDriveWhenASolveSavesItself()
        shouldSoundTheDiskDriveWhenSavingFromTheList()
        shouldBlinkAFewTimesAndStop()
        shouldFlashTheSaveButtonWhenASolveSavesItself()
        shouldFlashTheLoadButtonWhenALayoutLoads()
        shouldSaveEveryDifferentSolveByItself()
        shouldKeepWhatThePlayerSavedWhenSolvedAgain()
        shouldSaveWithTheSaveButtonAndSaySo()
        shouldOpenTheListWithTheLoadButton()
        shouldMoveTheListByItsTitle()
        shouldKeepTheMovedListOnTheBoard()
        shouldShowTheLayoutUnderTheMouseOnTheBoard()
        shouldSaveTheLayoutAndLoadItAgain()
        shouldSaveASolveByItself()
        shouldNotSaveTheSameSolveTwice()
        shouldSaveNothingWithoutAFolder()
        shouldListTheNewestSaveFirst()
        shouldOpenTheLevelAsItWasWhenItHasChangedSince()
        shouldLoadASaveFromTheListAndClose()
        shouldSaveFromTheListAndCloseItWithItsButton()
        shouldDeleteASave()
    end
    return nothing
end
