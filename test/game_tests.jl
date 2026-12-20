three_small_quests() = Campaign("Test", [small_quest(; ball_x) for ball_x in (100, 101, 102)])

function shouldOnlyUnlockFirstQuestAtTheStart()
    #given
    game = Game(three_small_quests())

    #then
    @test [is_unlocked(game, index) for index in 1:3] == [true, false, false]
    return nothing
end

function shouldNotOpenLockedQuest()
    #given
    game = Game(three_small_quests())

    #when
    click!(game, middle_of(quest_card(2)))

    #then
    @test is_choosing(game)
    return nothing
end

function shouldUnlockNextQuestOnceAllBeforeItAreSolved()
    #given
    game = Game(three_small_quests())

    #when
    solve_small_quest!(game)

    #then
    @test [is_unlocked(game, index) for index in 1:3] == [true, true, false]
    return nothing
end

# The first quest may have changed since, so that it has to be solved again.
function shouldKeepSolvedQuestOpenWhenEarlierOneIsNotSolved()
    #given
    folder = mktempdir()
    quests = three_small_quests()
    solve_small_quest!(game_with(quests.quests[2], folder))

    #when
    game = Game(quests; folder)

    #then
    @test [is_unlocked(game, index) for index in 1:3] == [true, true, false]
    return nothing
end

function shouldExplainWhyQuestIsLocked()
    #given
    game = Game(three_small_quests())

    #then
    @test tooltip(game, middle_of(quest_card(1))) == ""
    @test tooltip(game, middle_of(quest_card(2))) == "First solve the quests above"
    return nothing
end

game_tests = [
    shouldOnlyUnlockFirstQuestAtTheStart,
    shouldNotOpenLockedQuest,
    shouldUnlockNextQuestOnceAllBeforeItAreSolved,
    shouldKeepSolvedQuestOpenWhenEarlierOneIsNotSolved,
    shouldExplainWhyQuestIsLocked,
]
