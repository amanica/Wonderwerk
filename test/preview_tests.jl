# Beside the list of puzzles, a level plays by itself.

# With only the first puzzle solved, the second is open and the third is the first locked one.
function wide_game(; titles=("A", "B", "C"), solved=1)
    game = Game(Adventure("Test", [small_puzzle(; title, ball_x=99 + k) for (k, title) in enumerate(titles)]))
    foreach(record -> record.solved = true, game.records[1:solved])
    resize!(game, 1920, 1080)
    # The preview starts at a random puzzle; these tests start at the first.
    game.preview.index = 1
    return game
end

function wait!(game, seconds)
    for _ in 1:round(Int, seconds / 0.05)
        advance!(game, 0.05)
    end
    return nothing
end

previewed(game) = Wonderwerk.previewed_puzzle(game).title

function shouldPreviewTheFirstPuzzleAtFirst()
    #given
    game = wide_game()

    #when
    wait!(game, 0.1)

    #then
    @test previewed(game) == "A"
    return nothing
end

function shouldStartThePreviewAtARandomPuzzleThatMayBeShown()
    #given
    adventure = Adventure("Test", [small_puzzle(; title, ball_x=99 + k) for (k, title) in enumerate(["A", "B", "C", "D", "E"])])

    #when
    starts = map(1:30) do _
        game = Game(adventure)
        foreach(record -> record.solved = true, game.records[1:2])
        resize!(game, 1920, 1080)
        wait!(game, 0.1)
        return previewed(game)
    end

    #then
    @test issubset(starts, ["A", "B", "C", "D"])
    @test length(unique(starts)) > 1
    return nothing
end

function shouldPlayTheSavedLayoutsOfAPuzzleOldestFirst()
    #given
    game = saving_game()
    Wonderwerk.save_layout!(game)
    place_ramp!(game, Point(500, 200))
    Wonderwerk.save_layout!(game)
    Wonderwerk.choose_puzzle!(game)
    resize!(game, 1920, 1080)
    wait!(game, 0.1)

    #when
    wait!(game, Wonderwerk.PREVIEW_SECONDS)

    #then
    @test game.preview.layout == 1
    @test [length(saved.parts) for saved in game.preview.layouts] == [0, 1]
    @test isempty(game.preview.workbench.placed)
    return nothing
end

function shouldPreviewTheNextPuzzleAfterAWhile()
    #given
    game = wide_game()

    #when
    wait!(game, Wonderwerk.PREVIEW_SECONDS + 0.1)

    #then
    @test previewed(game) == "B"
    return nothing
end

function shouldPreviewTheFirstPuzzleAgainAfterTheLast()
    #given
    game = wide_game(; solved=2)

    #when
    wait!(game, 3 * (Wonderwerk.PREVIEW_SECONDS + 0.1))

    #then
    @test previewed(game) == "A"
    return nothing
end

function shouldPreviewThePuzzleUnderTheMouseForAsLongAsItIsThere()
    #given
    game = wide_game()
    wait!(game, 0.1)

    #when
    Wonderwerk.point_at_preview!(game, middle_of(puzzle_card(game, 2)))
    wait!(game, 2 * Wonderwerk.PREVIEW_SECONDS)

    #then
    @test previewed(game) == "B"
    return nothing
end

function shouldGoOnFromThePuzzleThatWasUnderTheMouse()
    #given
    game = wide_game(; solved=2)
    Wonderwerk.point_at_preview!(game, middle_of(puzzle_card(game, 2)))
    wait!(game, 0.1)

    #when
    Wonderwerk.point_at_preview!(game, Point(1, 1))
    wait!(game, Wonderwerk.PREVIEW_SECONDS + 0.1)

    #then
    @test previewed(game) == "C"
    return nothing
end

function shouldPlayTheLevelInThePreviewAfterAMoment()
    #given
    game = wide_game()
    wait!(game, 0.1)
    still = Wonderwerk.is_running(game.preview.workbench)

    #when
    wait!(game, Wonderwerk.PREVIEW_START + 0.5)

    #then
    @test !still
    @test Wonderwerk.is_running(game.preview.workbench)
    return nothing
end

function shouldShowTheWholeLevelInThePreview()
    #given
    game = wide_game()

    #when
    wait!(game, 0.1)

    #then
    area = Wonderwerk.preview_picture(game)
    view = game.preview.workbench.view
    @test board(view).width ≈ area.width
    @test board(view).height ≈ area.height
    @test view.is_fitted
    return nothing
end

function shouldFillTheRoomBesideTheList()
    #given
    game = wide_game()

    #when
    area = Wonderwerk.preview_area(game)

    #then
    @test area.x > Wonderwerk.list_track(game).x
    @test area.x + area.width < 1920
    @test area.y + area.height < 1080 - Wonderwerk.HINT_HEIGHT
    @test area.width > 900
    return nothing
end

function shouldShowNoPreviewWithoutRoomBesideTheList()
    #given
    game = wide_game()
    resize!(game, 1000, 700)

    #when
    wait!(game, 0.1)

    #then
    @test Wonderwerk.preview_area(game) === nothing
    @test game.preview.workbench === nothing
    return nothing
end

# The first locked puzzle is a taste of what comes next; those after it stay a surprise.
function shouldPreviewOnlyOpenPuzzlesAndTheFirstLockedOne()
    #given
    game = wide_game(; titles=("A", "B", "C", "D"), solved=1)

    #when
    shown = String[]
    for _ in 1:4
        wait!(game, Wonderwerk.PREVIEW_SECONDS + 0.1)
        push!(shown, previewed(game))
    end

    #then
    @test shown == ["B", "C", "A", "B"]
    return nothing
end

function shouldNotPreviewALaterLockedPuzzleUnderTheMouse()
    #given
    game = wide_game(; titles=("A", "B", "C", "D"), solved=1)
    wait!(game, 0.1)

    #when
    Wonderwerk.point_at_preview!(game, middle_of(puzzle_card(game, 4)))
    wait!(game, 0.1)

    #then
    @test previewed(game) == "A"
    return nothing
end

# One layout saved with a ramp from the inventory, and back at the list of puzzles.
function game_with_a_saved_layout()
    game = saving_game()
    place_ramp!(game, Point(500, 200))
    Wonderwerk.save_layout!(game)
    Wonderwerk.choose_puzzle!(game)
    resize!(game, 1920, 1080)
    wait!(game, 0.1)
    return game
end

preview_ramp(game) = last(game.preview.workbench.placed).part

function shouldPlayASavedLayoutInThePreviewAfterThePuzzleAsItIs()
    #given
    game = game_with_a_saved_layout()
    untouched = length(game.preview.workbench.placed)

    #when
    wait!(game, Wonderwerk.PREVIEW_SECONDS)

    #then
    @test untouched == 0
    @test game.preview.layout == 1
    @test length(game.preview.workbench.placed) == 1
    return nothing
end

function shouldGlideTheSavedPartsSlowlyIntoPlaceBeforeTheyPlay()
    #given
    game = game_with_a_saved_layout()
    wait!(game, Wonderwerk.PREVIEW_SECONDS)

    #when
    wait!(game, Wonderwerk.GLIDE_SECONDS / 2)

    #then
    ramp = preview_ramp(game)
    @test Wonderwerk.distance(Point(ramp.x, ramp.y), Point(500, 200)) > 1
    @test !Wonderwerk.is_running(game.preview.workbench)

    #when
    wait!(game, Wonderwerk.GLIDE_SECONDS / 2 + 0.1)

    #then
    ramp = preview_ramp(game)
    @test Wonderwerk.distance(Point(ramp.x, ramp.y), Point(500, 200)) < 0.01

    #when
    wait!(game, Wonderwerk.PREVIEW_START)

    #then
    @test Wonderwerk.is_running(game.preview.workbench)
    return nothing
end

function shouldShowThePuzzleAsItIsAgainAfterItsSavedLayouts()
    #given
    game = game_with_a_saved_layout()

    #when
    wait!(game, 2 * Wonderwerk.PREVIEW_SECONDS + Wonderwerk.GLIDE_SECONDS + 0.2)

    #then
    @test game.preview.layout == 0
    @test isempty(game.preview.workbench.placed)
    return nothing
end

preview_tests = [
    shouldStartThePreviewAtARandomPuzzleThatMayBeShown,
    shouldPlayTheSavedLayoutsOfAPuzzleOldestFirst,
    shouldPlayASavedLayoutInThePreviewAfterThePuzzleAsItIs,
    shouldGlideTheSavedPartsSlowlyIntoPlaceBeforeTheyPlay,
    shouldShowThePuzzleAsItIsAgainAfterItsSavedLayouts,
    shouldPreviewOnlyOpenPuzzlesAndTheFirstLockedOne,
    shouldNotPreviewALaterLockedPuzzleUnderTheMouse,
    shouldPreviewTheFirstPuzzleAtFirst,
    shouldPreviewTheNextPuzzleAfterAWhile,
    shouldPreviewTheFirstPuzzleAgainAfterTheLast,
    shouldPreviewThePuzzleUnderTheMouseForAsLongAsItIsThere,
    shouldGoOnFromThePuzzleThatWasUnderTheMouse,
    shouldPlayTheLevelInThePreviewAfterAMoment,
    shouldShowTheWholeLevelInThePreview,
    shouldFillTheRoomBesideTheList,
    shouldShowNoPreviewWithoutRoomBesideTheList,
]
