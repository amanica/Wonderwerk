three_small_puzzles() = Adventure("Test", [small_puzzle(; ball_x) for ball_x in (100, 101, 102)])

function shouldOnlyUnlockFirstPuzzleAtTheStart()
    #given
    game = Game(three_small_puzzles())

    #then
    @test [is_unlocked(game, index) for index in 1:3] == [true, false, false]
    return nothing
end

function shouldNotOpenLockedPuzzle()
    #given
    game = Game(three_small_puzzles())

    #when
    click!(game, middle_of(puzzle_card(2)))

    #then
    @test is_choosing(game)
    return nothing
end

function shouldUnlockNextPuzzleOnceAllBeforeItAreSolved()
    #given
    game = Game(three_small_puzzles())

    #when
    solve_small_puzzle!(game)

    #then
    @test [is_unlocked(game, index) for index in 1:3] == [true, true, false]
    return nothing
end

# The first puzzle may have changed since, so that it has to be solved again.
function shouldKeepSolvedPuzzleOpenWhenEarlierOneIsNotSolved()
    #given
    folder = mktempdir()
    puzzles = three_small_puzzles()
    solve_small_puzzle!(game_with(puzzles.puzzles[2], folder))

    #when
    game = Game(puzzles; folder)

    #then
    @test [is_unlocked(game, index) for index in 1:3] == [true, true, false]
    return nothing
end

function shouldExplainWhyPuzzleIsLocked()
    #given
    game = Game(three_small_puzzles())

    #then
    @test tooltip(game, middle_of(puzzle_card(1))) == ""
    @test tooltip(game, middle_of(puzzle_card(2))) == "First solve the puzzles above"
    return nothing
end

function just_solved_game()
    game = Game(three_small_puzzles())
    solve_small_puzzle!(game)
    return game
end

function shouldThrowConfettiWhenPuzzleIsSolved()
    #given
    game = Game(three_small_puzzles())
    @test isempty(confetti(game))

    #when
    click!(game, middle_of(puzzle_card(1)))

    #then
    @test isempty(confetti(game))

    #when
    solve_small_puzzle!(game)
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
    solve_small_puzzle!(game)
    advance!(game, 0.5)

    #then
    @test !isempty(confetti(game))
    @test is_next_highlighted(game)
    return nothing
end

function shouldHighlightNextButtonOncePuzzleIsSolved()
    #given
    game = Game(three_small_puzzles())
    click!(game, middle_of(puzzle_card(1)))
    @test !is_next_highlighted(game)

    #when
    solve_small_puzzle!(game)

    #then
    @test is_next_highlighted(game)

    #when
    click!(game, middle_of(NEXT_BUTTON))

    #then
    @test !is_next_highlighted(game)
    @test isempty(confetti(game))
    return nothing
end

function shouldCelebrateTheLastPuzzleWithoutNextButton()
    #given
    game = Game(Adventure("Test", [small_puzzle(; ball_x=100)]))

    #when
    solve_small_puzzle!(game)
    advance!(game, 0.5)

    #then
    @test !isempty(confetti(game))
    @test !is_next_highlighted(game)
    return nothing
end

function shouldOnlyHighlightCloseButtonAfterTheLastPuzzle()
    #given
    last_one = Game(Adventure("Test", [small_puzzle(; ball_x=100)]))

    #when
    solve_small_puzzle!(last_one)

    #then
    @test is_close_highlighted(last_one)
    @test !is_close_highlighted(just_solved_game())
    return nothing
end

function shouldGoBackToThePuzzlesWithTheCloseButton()
    #given
    game = Game(three_small_puzzles())
    click!(game, middle_of(puzzle_card(1)))

    #then
    @test tooltip(game, middle_of(CLOSE_BUTTON)) == "Back to the puzzles (ESC)"

    #when
    click!(game, middle_of(CLOSE_BUTTON))

    #then
    @test is_choosing(game)
    return nothing
end

function shouldSayWhatToDoInThePuzzleList()
    #given
    game = Game(Adventure("Test", [small_puzzle(; ball_x=100, hints=[Hint(Wonderwerk.MOVED, "Drag")])]))

    #then
    @test hint(game) == "Click a puzzle to play it."

    #when
    click!(game, middle_of(puzzle_card(1)))

    #then
    @test hint(game) == "Drag"

    #when
    solve_small_puzzle!(game)
    click!(game, middle_of(CLOSE_BUTTON))

    #then
    @test hint(game) == "All solved! Click a puzzle to play it again."
    return nothing
end

# The line at the bottom is as high as on the board.
function shouldScrollThePuzzleListToTheLastPuzzle()
    #given
    game = Game(; folder=mktempdir())
    resize!(game, Wonderwerk.LEAST_WIDTH, Wonderwerk.LEAST_HEIGHT)
    bottom = Wonderwerk.LEAST_HEIGHT - Wonderwerk.HINT_HEIGHT

    #when
    Wonderwerk.scroll_puzzles!(game, 10_000)
    at_end = Wonderwerk.puzzle_card(game, length(game.adventure.puzzles))
    Wonderwerk.scroll_puzzles!(game, -10_000)
    at_start = Wonderwerk.puzzle_card(game, 1)

    #then
    @test bottom - 60 < at_end.y + at_end.height <= bottom
    @test at_start == puzzle_card(1)
    return nothing
end

# A sample out of range stops the game while it loads its sounds.
function shouldMakeEverySoundIntoAWavFile()
    #when
    sizes = [length(Wonderwerk.wav(sound)) for sound in instances(Sound)]

    #then
    @test all(>(44), sizes)
    return nothing
end

function shouldShowNoPuzzleListBarWhenAllPuzzlesFit()
    #given
    game = Game(; folder=mktempdir())

    #when
    resize!(game, Wonderwerk.LEAST_WIDTH, 2000)

    #then
    @test Wonderwerk.list_bar(game) === nothing
    return nothing
end

function shouldScrollToTheLastPuzzleByDraggingTheListBar()
    #given
    game = Game(; folder=mktempdir())
    resize!(game, Wonderwerk.LEAST_WIDTH, Wonderwerk.LEAST_HEIGHT)
    bar = Wonderwerk.list_bar(game)
    bottom = Wonderwerk.LEAST_HEIGHT - Wonderwerk.HINT_HEIGHT

    #when
    Wonderwerk.point_at_list!(game, middle_of(bar), true)
    Wonderwerk.point_at_list!(game, middle_of(bar) + Point(0, 1000), true)
    Wonderwerk.point_at_list!(game, middle_of(bar) + Point(0, 1000), false)

    #then
    last_card = Wonderwerk.puzzle_card(game, length(game.adventure.puzzles))
    @test bottom - 60 < last_card.y + last_card.height <= bottom
    return nothing
end

function shouldScrollThePuzzleListAPageWhenClickingBelowItsBar()
    #given
    game = Game(; folder=mktempdir())
    resize!(game, Wonderwerk.LEAST_WIDTH, Wonderwerk.LEAST_HEIGHT)
    bar = Wonderwerk.list_bar(game)
    below = Point(middle_of(bar).x, Wonderwerk.LEAST_HEIGHT - Wonderwerk.HINT_HEIGHT - 2)

    #when
    Wonderwerk.point_at_list!(game, below, true)
    Wonderwerk.point_at_list!(game, below, false)

    #then
    @test game.list_scroll > 0
    @test Wonderwerk.list_bar(game).y > bar.y
    return nothing
end

function shouldOpenThePuzzleUnderTheMouseAfterScrolling()
    #given
    game = Game(; folder=mktempdir())
    resize!(game, Wonderwerk.LEAST_WIDTH, Wonderwerk.LEAST_HEIGHT)
    foreach(record -> record.solved = true, game.records)
    last_puzzle = length(game.adventure.puzzles)
    Wonderwerk.scroll_puzzles!(game, 10_000)

    #when
    click!(game, Point(400, Wonderwerk.LEAST_HEIGHT - Wonderwerk.HINT_HEIGHT - 10))

    #then
    @test game.current == last_puzzle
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

function shouldAskForANewerVersionAtMostOnceAnHour()
    #given
    never, start = -Inf, 1000.0

    #when
    ask(last_asked, now) = Wonderwerk.is_time_to_ask(last_asked, now)

    #then
    @test ask(never, start)
    @test !ask(start, start + 3599)
    @test ask(start, start + 3600)
    return nothing
end

function shouldSayHowToGetTheUpdate()
    #given
    packaged, from_source = true, false

    #when
    says(is_packaged, can_update=false) = Wonderwerk.update_text(is_packaged, can_update)

    #then
    @test says(packaged) == "New update landed! Click to download"
    @test says(packaged, true) == "New update landed! Click to update"
    @test says(from_source) == "New update landed! Restart to get it"
    return nothing
end

function shouldSayHowFarTheUpdateIs()
    #given
    says(stage, share=0.0) = Wonderwerk.update_text(true, true, stage, share)

    #then
    @test says(Wonderwerk.DOWNLOADING, 0.434) == "Downloading the update: 43%"
    @test says(Wonderwerk.DOWNLOADED) == "Update downloaded. Restarting"
    @test says(Wonderwerk.UPDATE_FAILED) == "The update failed. Click to download it yourself"
    return nothing
end

# On Linux the launcher installs what the game downloads; on Windows the game starts the setup program.
function shouldUpdateItselfWhereItKnowsWhereToPutTheUpdate()
    #given
    linux = Dict("WONDERWERK_UPDATE_FILE" => "/home/player/.cache/wonderwerk/update.run")

    #then
    @test Wonderwerk.update_file(linux, false) == "/home/player/.cache/wonderwerk/update.run"
    @test Wonderwerk.update_file(Dict{String,String}(), false) == ""
    @test endswith(Wonderwerk.update_file(Dict{String,String}(), true), "wonderwerk-windows-x86_64-setup.exe")
    @test Wonderwerk.update_build(false) == Wonderwerk.LINUX_BUILD
    @test Wonderwerk.update_build(true) == Wonderwerk.WINDOWS_BUILD
    return nothing
end

# Not in the middle of a puzzle: the player goes back to the list first.
function shouldRestartForTheUpdateOnlyOnThePuzzleList()
    #given
    game = Game(three_small_puzzles())

    #when
    on_list = Wonderwerk.should_restart(game, Wonderwerk.DOWNLOADED)
    Wonderwerk.open_puzzle!(game, 1)
    in_puzzle = Wonderwerk.should_restart(game, Wonderwerk.DOWNLOADED)

    #then
    @test on_list
    @test !in_puzzle
    @test !Wonderwerk.should_restart(Game(three_small_puzzles()), Wonderwerk.DOWNLOADING)
    return nothing
end

# A copy of the tutorial, for the game to read again while it is being changed.
function copied_puzzles()
    folder = mktempdir()
    tutorial = joinpath(pkgdir(Wonderwerk), "adventures", "oupas-workshop")
    for file in readdir(tutorial)
        cp(joinpath(tutorial, file), joinpath(folder, file))
    end
    return folder
end

function retitle_first_puzzle(folder, title)
    file = joinpath(folder, "01-oupas-lost-marbles.toml")
    text = replace(read(file, String), r"^title = .*$"m => "title = \"$title\""; count=1)
    write(file, text)
    return nothing
end

function shouldReadThePuzzlesAgainWhenGoingBackToThem()
    #given
    folder = copied_puzzles()
    game = Game(Wonderwerk.read_adventure(folder); puzzle_folder=folder)
    Wonderwerk.open_puzzle!(game, 1)
    retitle_first_puzzle(folder, "Changed while playing")

    #when
    Wonderwerk.choose_puzzle!(game)

    #then
    @test first(game.adventure.puzzles).title == "Changed while playing"
    return nothing
end

function shouldKeepThePuzzlesWhenTheyCannotBeReadAgain()
    #given
    folder = copied_puzzles()
    game = Game(Wonderwerk.read_adventure(folder); puzzle_folder=folder)
    title = first(game.adventure.puzzles).title
    Wonderwerk.open_puzzle!(game, 1)
    write(joinpath(folder, "01-oupas-lost-marbles.toml"), "title = ")

    #when
    redirect_stdout(devnull) do
        Wonderwerk.choose_puzzle!(game)
    end

    #then
    @test first(game.adventure.puzzles).title == title
    return nothing
end

function shouldNotReadThePuzzlesAgainWithoutAFolder()
    #given
    folder = copied_puzzles()
    game = Game(Wonderwerk.read_adventure(folder))
    title = first(game.adventure.puzzles).title
    Wonderwerk.open_puzzle!(game, 1)
    retitle_first_puzzle(folder, "Changed while playing")

    #when
    Wonderwerk.choose_puzzle!(game)

    #then
    @test first(game.adventure.puzzles).title == title
    return nothing
end

function change_first_goal(folder, goal)
    file = joinpath(folder, "01-oupas-lost-marbles.toml")
    write(file, replace(read(file, String), r"^goal = .*$"m => "goal = \"$goal\""; count=1))
    return nothing
end

function shouldReadThePuzzleAgainWhenStartingItOver()
    #given
    folder = copied_puzzles()
    game = Game(Wonderwerk.read_adventure(folder); puzzle_folder=folder)
    Wonderwerk.open_puzzle!(game, 1)
    change_first_goal(folder, "Changed while playing")

    #when
    click!(game, middle_of(START_OVER_BUTTON))

    #then
    @test game.workbench.puzzle.goal == "Changed while playing"
    @test game.current == 1
    return nothing
end

function shouldFindThePuzzleByItsPlaceWhenItsTitleChanged()
    #given
    folder = copied_puzzles()
    game = Game(Wonderwerk.read_adventure(folder); puzzle_folder=folder)
    Wonderwerk.open_puzzle!(game, 1)
    retitle_first_puzzle(folder, "Changed while playing")

    #when
    Wonderwerk.start_over!(game)

    #then
    @test game.workbench.puzzle.title == "Changed while playing"
    return nothing
end

function shouldStartOverOnTheSameWorkbenchWithoutAPuzzleFolder()
    #given
    game = Game(three_small_puzzles())
    Wonderwerk.open_puzzle!(game, 1)
    workbench = game.workbench

    #when
    click!(game, middle_of(START_OVER_BUTTON))

    #then
    @test game.workbench === workbench
    @test workbench.before_start_over !== nothing
    return nothing
end

function shouldOnlyReadPuzzlesAgainFromACheckout()
    #given
    packaged, from_source = true, false

    #then
    @test Wonderwerk.puzzle_folder(packaged) == ""
    @test isfile(joinpath(Wonderwerk.puzzle_folder(from_source), "adventure.toml"))
    return nothing
end

with_draft() = Adventure("Test", [small_puzzle(; title="A"), small_puzzle(; title="B"), Puzzle("Draft", "G"; is_draft=true)])

function shouldOpenADraftBeforeThePuzzlesAreSolved()
    #given
    game = Game(with_draft())

    #then
    @test [is_unlocked(game, index) for index in 1:3] == [true, false, true]
    return nothing
end

function shouldCountTheAdventureSolvedWithoutItsDrafts()
    #given
    game = Game(with_draft())

    #when
    foreach(record -> record.solved = true, game.records[1:2])

    #then
    @test Wonderwerk.is_adventure_solved(game)
    return nothing
end

function shouldLeaveDraftsOutOfTheOrderAndThePackage()
    #given
    adventure = with_draft()

    #then
    @test out_of_order(adventure) == String[]
    @test [puzzle.title for puzzle in Wonderwerk.without_drafts(adventure).puzzles] == ["A", "B"]
    return nothing
end

function shouldShowATooltipOnlyOnceTheMouseHasRested()
    #given
    game = Game(three_small_puzzles())
    click!(game, middle_of(puzzle_card(1)))
    on_close = middle_of(CLOSE_BUTTON)

    #when
    at_first = Wonderwerk.wait_for_tooltip!(game, on_close, 0.3)
    a_little_later = Wonderwerk.wait_for_tooltip!(game, on_close, 0.3)

    #then
    @test at_first == ""
    @test a_little_later == "Back to the puzzles (ESC)"
    return nothing
end

function shouldWaitAgainForTheTooltipOfSomethingElse()
    #given
    game = Game(three_small_puzzles())
    click!(game, middle_of(puzzle_card(1)))
    Wonderwerk.wait_for_tooltip!(game, middle_of(CLOSE_BUTTON), 0.6)

    #when
    elsewhere = Wonderwerk.wait_for_tooltip!(game, middle_of(Wonderwerk.HELP_BUTTON), 0.1)

    #then
    @test elsewhere == ""
    return nothing
end

game_tests = [
    shouldShowATooltipOnlyOnceTheMouseHasRested,
    shouldWaitAgainForTheTooltipOfSomethingElse,
    shouldOpenADraftBeforeThePuzzlesAreSolved,
    shouldCountTheAdventureSolvedWithoutItsDrafts,
    shouldLeaveDraftsOutOfTheOrderAndThePackage,
    shouldReadThePuzzlesAgainWhenGoingBackToThem,
    shouldKeepThePuzzlesWhenTheyCannotBeReadAgain,
    shouldNotReadThePuzzlesAgainWithoutAFolder,
    shouldOnlyReadPuzzlesAgainFromACheckout,
    shouldReadThePuzzleAgainWhenStartingItOver,
    shouldFindThePuzzleByItsPlaceWhenItsTitleChanged,
    shouldStartOverOnTheSameWorkbenchWithoutAPuzzleFolder,
    shouldSayHowToGetTheUpdate,
    shouldSayHowFarTheUpdateIs,
    shouldUpdateItselfWhereItKnowsWhereToPutTheUpdate,
    shouldRestartForTheUpdateOnlyOnThePuzzleList,
    shouldAskForANewerVersionAtMostOnceAnHour,
    shouldTellWhenTheNewestBuildIsAnotherCommit,
    shouldShowTheVersionTheLaunchScriptFound,
    shouldOnlyHighlightCloseButtonAfterTheLastPuzzle,
    shouldGoBackToThePuzzlesWithTheCloseButton,
    shouldSayWhatToDoInThePuzzleList,
    shouldScrollThePuzzleListToTheLastPuzzle,
    shouldOpenThePuzzleUnderTheMouseAfterScrolling,
    shouldShowNoPuzzleListBarWhenAllPuzzlesFit,
    shouldMakeEverySoundIntoAWavFile,
    shouldScrollToTheLastPuzzleByDraggingTheListBar,
    shouldScrollThePuzzleListAPageWhenClickingBelowItsBar,
    shouldThrowConfettiWhenPuzzleIsSolved,
    shouldSpreadConfettiOverTheWholeWindow,
    shouldStopConfettiAfterSomeSeconds,
    shouldStopCelebratingAfterRewindAndCelebrateAgain,
    shouldHighlightNextButtonOncePuzzleIsSolved,
    shouldCelebrateTheLastPuzzleWithoutNextButton,
    shouldOnlyUnlockFirstPuzzleAtTheStart,
    shouldNotOpenLockedPuzzle,
    shouldUnlockNextPuzzleOnceAllBeforeItAreSolved,
    shouldKeepSolvedPuzzleOpenWhenEarlierOneIsNotSolved,
    shouldExplainWhyPuzzleIsLocked,
]
