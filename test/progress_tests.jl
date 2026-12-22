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

record(game) = Wonderwerk.quest_record(game, 1)

# The ball of this quest falls beside the basket.
missing_quest() = small_quest(; ball_x=500)

crowned_quest() = Quest(
    "T",
    "G";
    fixed=[Floor(6), Ball(100, 300, 18), Basket(100, 12, 110, 70)],
    bonus=Wonderwerk.Bonus("Use no parts"; most_parts=0),
)

function shouldKeepEachQuestsProgressInAFileNamedAfterIt()
    #given
    folder = mktempdir()

    #when
    solve_small_quest!(game_with(small_quest(; title="Into the basket!"), folder))

    #then
    @test isfile(joinpath(folder, "test", "into-the-basket.txt"))
    return nothing
end

function shouldCountRunsAndTimeWhileNotSolved()
    #given
    game = game_with(missing_quest(), "")
    click!(game, middle_of(quest_card(1)))

    #when
    start!(game.workbench)
    advance!(game, 2.0)
    stop!(game.workbench)
    start!(game.workbench)
    advance!(game, 1.0)

    #then
    @test record(game).runs == 2
    @test record(game).seconds ≈ 3.0
    @test record(game).runs_to_solve == 0
    return nothing
end

function shouldNoteRunsAndTimeItTookToSolve()
    #given
    game = game_with(small_quest(), "")

    #when
    solve_small_quest!(game)

    #then
    @test record(game).runs_to_solve == 1
    @test record(game).seconds_to_solve ≈ 4.0
    return nothing
end

function shouldNoteRunsAndTimeItTookToEarnTheCrown()
    #given
    game = game_with(crowned_quest(), "")

    #when
    solve_small_quest!(game)

    #then
    @test Wonderwerk.has_crown(game, 1)
    @test record(game).runs_to_crown == 1
    @test record(game).seconds_to_crown ≈ 4.0
    return nothing
end

function shouldRememberStatsNextTime()
    #given
    folder = mktempdir()
    solve_small_quest!(game_with(small_quest(), folder))

    #when
    game = game_with(small_quest(), folder)

    #then
    @test is_done(game, 1)
    @test record(game).runs == 1
    @test record(game).seconds_to_solve ≈ 4.0
    return nothing
end

function shouldIgnoreAQuestFileThatWasChangedByHand()
    #given
    folder = mktempdir()
    game_with(missing_quest(), folder) |> try_small_quest!
    file = joinpath(folder, "test", "t.txt")
    write(file, replace(read(file, String), "solved no" => "solved yes"))

    #when
    game = game_with(missing_quest(), folder)

    #then
    @test !is_done(game, 1)
    @test record(game).runs == 0
    return nothing
end

function shouldStartAfreshWhenThePuzzleChanged()
    #given
    folder = mktempdir()
    solve_small_quest!(game_with(small_quest(), folder))

    #when
    game = game_with(small_quest(; ball_x=101), folder)

    #then
    @test !is_done(game, 1)
    @test record(game).runs == 0
    return nothing
end

function shouldMoveOldProgressFilesIntoQuestFiles()
    #given
    folder = mktempdir()
    quest = crowned_quest()
    write(joinpath(folder, "solved"), quest_hash(quest) * " T\n")
    write(joinpath(folder, "starred"), Wonderwerk.bonus_hash(quest) * " T\n")
    write(joinpath(folder, "crowned"), "0123456789abcdef Other\n")

    #when
    game = game_with(quest, folder)

    #then
    @test is_done(game, 1)
    @test Wonderwerk.has_crown(game, 1)
    @test isfile(joinpath(folder, "test", "t.txt"))
    @test !any(isfile(joinpath(folder, name)) for name in ("solved", "starred", "crowned", "tried"))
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

function shouldSayWhatTheDialIsWhenPointedAt()
    #given
    game = Game(three_small_quests())
    try_small_quest!(game)
    Wonderwerk.choose_quest!(game)
    dial = Wonderwerk.icon_spot(quest_card(game, 1), 1)

    #when
    words = tooltip(game, dial)

    #then
    @test startswith(words, "How hard this quest is: ")
    return nothing
end

function shouldCountCampaignSolvedOnceEveryQuestIs()
    #given
    game = Game(three_small_quests())
    records = game.records[1:2]

    #when
    foreach(record -> record.solved = true, records)
    partly = Wonderwerk.is_campaign_solved(game)
    game.records[3].solved = true

    #then
    @test !partly
    @test Wonderwerk.is_campaign_solved(game)
    return nothing
end

function shouldCountCampaignCrownedOnceEveryBonusIsMet()
    #given
    game = Game(Campaign("Test", [crowned_quest(), small_quest(; title="No bonus")]))
    before = Wonderwerk.is_campaign_crowned(game)

    #when
    game.records[1].crowned = true

    #then
    @test !before
    @test Wonderwerk.is_campaign_crowned(game)
    @test !Wonderwerk.is_campaign_crowned(Game(three_small_quests()))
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
    first_one, second_one = small_quest(), small_quest(; title="U", ball_x=101)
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
    shouldSayWhatTheDialIsWhenPointedAt,
    shouldCountCampaignSolvedOnceEveryQuestIs,
    shouldCountCampaignCrownedOnceEveryBonusIsMet,
    shouldKeepEachQuestsProgressInAFileNamedAfterIt,
    shouldCountRunsAndTimeWhileNotSolved,
    shouldNoteRunsAndTimeItTookToSolve,
    shouldNoteRunsAndTimeItTookToEarnTheCrown,
    shouldRememberStatsNextTime,
    shouldStartAfreshWhenThePuzzleChanged,
    shouldIgnoreAQuestFileThatWasChangedByHand,
    shouldMoveOldProgressFilesIntoQuestFiles,
    shouldRememberTriedQuestNextTime,
    shouldAskToPlayChangedQuestAgain,
    shouldRememberQuestsThatWereSolvedBefore,
    shouldStillPlayWhenProgressCannotBeSaved,
]
