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

function just_solved_game()
    game = Game(three_small_quests())
    solve_small_quest!(game)
    return game
end

function shouldThrowConfettiWhenQuestIsSolved()
    #given
    game = Game(three_small_quests())
    @test isempty(confetti(game))

    #when
    click!(game, middle_of(quest_card(1)))

    #then
    @test isempty(confetti(game))

    #when
    solve_small_quest!(game)
    advance!(game, 0.5)
    before = [piece.at for piece in confetti(game)]
    advance!(game, 0.5)
    after = [piece.at for piece in confetti(game)]

    #then
    @test length(before) >= 50
    @test before != after
    return nothing
end

function shouldSpreadConfettiOverTheWholeWindow()
    for width in (1020, 1890)
        #given
        game = just_solved_game()
        resize!(game, width, 1052)

        #when
        advance!(game, 1.0)
        across = [piece.at.x for piece in confetti(game)]

        #then
        @test minimum(across) < 0.2 * width
        @test maximum(across) > 0.8 * width
    end
    return nothing
end

function shouldStopConfettiAfterSomeSeconds()
    #given
    game = just_solved_game()

    #when
    for _ in 1:100
        advance!(game, 0.1)
    end

    #then
    @test isempty(confetti(game))
    @test is_next_highlighted(game)
    return nothing
end

function shouldStopCelebratingAfterRewindAndCelebrateAgain()
    #given
    game = just_solved_game()
    advance!(game, 0.5)

    #when
    click!(game, middle_of(RESET_BUTTON))
    advance!(game, 0.1)

    #then
    @test isempty(confetti(game))
    @test !is_next_highlighted(game)

    #when
    solve_small_quest!(game)
    advance!(game, 0.5)

    #then
    @test !isempty(confetti(game))
    @test is_next_highlighted(game)
    return nothing
end

function shouldHighlightNextButtonOnceQuestIsSolved()
    #given
    game = Game(three_small_quests())
    click!(game, middle_of(quest_card(1)))
    @test !is_next_highlighted(game)

    #when
    solve_small_quest!(game)

    #then
    @test is_next_highlighted(game)

    #when
    click!(game, middle_of(NEXT_BUTTON))

    #then
    @test !is_next_highlighted(game)
    @test isempty(confetti(game))
    return nothing
end

function shouldCelebrateTheLastQuestWithoutNextButton()
    #given
    game = Game(Campaign("Test", [small_quest(; ball_x=100)]))

    #when
    solve_small_quest!(game)
    advance!(game, 0.5)

    #then
    @test !isempty(confetti(game))
    @test !is_next_highlighted(game)
    return nothing
end

function shouldOnlyHighlightCloseButtonAfterTheLastQuest()
    #given
    last_one = Game(Campaign("Test", [small_quest(; ball_x=100)]))

    #when
    solve_small_quest!(last_one)

    #then
    @test is_close_highlighted(last_one)
    @test !is_close_highlighted(just_solved_game())
    return nothing
end

function shouldGoBackToTheQuestsWithTheCloseButton()
    #given
    game = Game(three_small_quests())
    click!(game, middle_of(quest_card(1)))

    #then
    @test tooltip(game, middle_of(CLOSE_BUTTON)) == "Back to the quests (ESC)"

    #when
    click!(game, middle_of(CLOSE_BUTTON))

    #then
    @test is_choosing(game)
    return nothing
end

function shouldSayWhatToDoInTheQuestList()
    #given
    game = Game(Campaign("Test", [small_quest(; ball_x=100, hints=[Hint(Wonderwerk.MOVED, "Drag")])]))

    #then
    @test hint(game) == "Click a quest to play it."

    #when
    click!(game, middle_of(quest_card(1)))

    #then
    @test hint(game) == "Drag"

    #when
    solve_small_quest!(game)
    click!(game, middle_of(CLOSE_BUTTON))

    #then
    @test hint(game) == "All solved! Click a quest to play it again."
    return nothing
end

# The line at the bottom is as high as on the board.
function shouldKeepQuestCardsAboveTheBottomLineInTheSmallestWindow()
    #given
    cards = [quest_card(index) for index in eachindex(first(campaigns()).quests)]

    #then
    @test all(card -> card.y + card.height <= Wonderwerk.LEAST_HEIGHT - Wonderwerk.HINT_HEIGHT, cards)
    @test all(cards[k].y + cards[k].height < cards[k + 1].y for k in 1:(length(cards) - 1))
    return nothing
end

function shouldShowTheVersionTheLaunchScriptFound()
    #given
    found = Dict("WONDERWERK_VERSION" => "3f2a9c1 2026-12-21 10:04")
    unknown = Dict{String,String}()

    #when
    shown = (Wonderwerk.version_text(found), Wonderwerk.version_text(unknown))

    #then
    @test shown == ("Version 3f2a9c1 2026-12-21 10:04", "")
    return nothing
end

function shouldTellWhenTheNewestBuildIsAnotherCommit()
    #given
    ours = "3f2a9c1 2026-12-21 10:04"
    same = "3f2a9c1e5b7d02a4c6e8f0a1b3c5d7e9f1a3b5c7\n"
    other = "8d0e4b2a6c1f3e5d7b9a0c2e4f6a8b0d2c4e6f8a"

    #when
    newer(version, newest) = Wonderwerk.is_newer_available(version, newest)

    #then
    @test newer(ours, other)
    @test newer("3f2a9c1 2026-12-21 10:04 + changes", other)
    @test !newer(ours, same)
    @test !newer(ours, "")
    @test !newer("", other)
    return nothing
end

game_tests = [
    shouldTellWhenTheNewestBuildIsAnotherCommit,
    shouldShowTheVersionTheLaunchScriptFound,
    shouldOnlyHighlightCloseButtonAfterTheLastQuest,
    shouldGoBackToTheQuestsWithTheCloseButton,
    shouldSayWhatToDoInTheQuestList,
    shouldKeepQuestCardsAboveTheBottomLineInTheSmallestWindow,
    shouldThrowConfettiWhenQuestIsSolved,
    shouldSpreadConfettiOverTheWholeWindow,
    shouldStopConfettiAfterSomeSeconds,
    shouldStopCelebratingAfterRewindAndCelebrateAgain,
    shouldHighlightNextButtonOnceQuestIsSolved,
    shouldCelebrateTheLastQuestWithoutNextButton,
    shouldOnlyUnlockFirstQuestAtTheStart,
    shouldNotOpenLockedQuest,
    shouldUnlockNextQuestOnceAllBeforeItAreSolved,
    shouldKeepSolvedQuestOpenWhenEarlierOneIsNotSolved,
    shouldExplainWhyQuestIsLocked,
]
