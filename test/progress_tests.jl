# Progress is kept in a folder that each test makes for itself.

small_quest(; title="T", goal="G", hints=Hint[], ball_x=100, inventory=[]) = Quest(
    title, goal; fixed=[Floor(6), Ball(ball_x, 300, 18), Basket(100, 12, 110, 70)], hints, inventory
)

function shouldKeepHashWhenOnlyWordsChange()
    #given
    before = small_quest()
    after = small_quest(;
        title="Other", goal="Other", hints=[Hint(Wonderwerk.MOVED, "Drag something")]
    )

    #then
    @test quest_hash(before) == quest_hash(after)
    return nothing
end

function shouldChangeHashWhenPuzzleChanges()
    #given
    original = small_quest()
    moved = small_quest(; ball_x=101)
    extra = small_quest(; inventory=["ramp" => Ramp(0, 0, 0, 100)])

    #then
    @test allunique(quest_hash.([original, moved, extra]))
    return nothing
end

# The ball of the small quest falls straight into the basket.
function solve_small_quest!(game)
    click!(game, middle_of(quest_card(1)))
    start!(game.workbench)
    advance!(game, 4.0)
    return nothing
end

game_with(quest, folder) = Game(Campaign("Test", [quest]); folder)

function try_small_quest!(game)
    click!(game, middle_of(quest_card(1)))
    start!(game.workbench)
    advance!(game, 0.1)
    return nothing
end

function shouldShowDifficultyOnlyOnceQuestIsTried()
    #given
    game = Game(three_small_quests())
    before = Wonderwerk.shows_difficulty(game, 1)

    #when
    try_small_quest!(game)

    #then
    @test !before
    @test Wonderwerk.shows_difficulty(game, 1)
    @test !Wonderwerk.shows_difficulty(game, 2)
    return nothing
end

function shouldRememberTriedQuestNextTime()
    #given
    folder = mktempdir()
    try_small_quest!(game_with(small_quest(), folder))

    #when
    game = game_with(small_quest(), folder)

    #then
    @test Wonderwerk.shows_difficulty(game, 1)
    return nothing
end

function shouldRememberSolvedQuestNextTime()
    #given
    folder = joinpath(mktempdir(), "not", "there", "yet")
    game = game_with(small_quest(), folder)
    @test !is_done(game, 1)

    #when
    solve_small_quest!(game)

    #then
    @test is_done(game_with(small_quest(), folder), 1)
    return nothing
end

function shouldAskToPlayChangedQuestAgain()
    #given
    folder = mktempdir()
    solve_small_quest!(game_with(small_quest(), folder))

    #when
    game = game_with(small_quest(; ball_x=101), folder)

    #then
    @test !is_done(game, 1)
    return nothing
end

function shouldRememberQuestsThatWereSolvedBefore()
    #given
    folder = mktempdir()
    first_one, second_one = small_quest(), small_quest(; ball_x=101)
    solve_small_quest!(game_with(first_one, folder))

    #when
    solve_small_quest!(game_with(second_one, folder))

    #then
    @test is_done(game_with(first_one, folder), 1)
    @test is_done(game_with(second_one, folder), 1)
    return nothing
end

function shouldStillPlayWhenProgressCannotBeSaved()
    #given
    blocked = joinpath(mktempdir(), "file")
    write(blocked, "in the way")
    game = game_with(small_quest(), blocked)

    #when
    solve_small_quest!(game)

    #then
    @test is_done(game, 1)
    @test read(blocked, String) == "in the way"
    return nothing
end

progress_tests = [
    shouldKeepHashWhenOnlyWordsChange,
    shouldChangeHashWhenPuzzleChanges,
    shouldRememberSolvedQuestNextTime,
    shouldShowDifficultyOnlyOnceQuestIsTried,
    shouldRememberTriedQuestNextTime,
    shouldAskToPlayChangedQuestAgain,
    shouldRememberQuestsThatWereSolvedBefore,
    shouldStillPlayWhenProgressCannotBeSaved,
]
