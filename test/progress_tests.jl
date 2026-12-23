# Progress is kept in a folder that each test makes for itself.

small_puzzle(; title="T", goal="G", hints=Hint[], ball_x=100, inventory=[]) = Puzzle(
    title, goal; fixed=[Floor(6), Ball(ball_x, 300, 18), Basket(100, 12, 110, 70)], hints, inventory
)

function shouldKeepHashWhenOnlyWordsChange()
    #given
    before = small_puzzle()
    after = small_puzzle(;
        title="Other", goal="Other", hints=[Hint(Wonderwerk.MOVED, "Drag something")]
    )

    #then
    @test puzzle_hash(before) == puzzle_hash(after)
    return nothing
end

function shouldChangeHashWhenPuzzleChanges()
    #given
    original = small_puzzle()
    moved = small_puzzle(; ball_x=101)
    extra = small_puzzle(; inventory=["ramp" => Ramp(0, 0, 0, 100)])

    #then
    @test allunique(puzzle_hash.([original, moved, extra]))
    return nothing
end

# The ball of the small puzzle falls straight into the basket.
function solve_small_puzzle!(game)
    click!(game, middle_of(puzzle_card(1)))
    start!(game.workbench)
    advance!(game, 4.0)
    return nothing
end

game_with(puzzle, folder) = Game(Adventure("Test", [puzzle]); folder)

function try_small_puzzle!(game)
    click!(game, middle_of(puzzle_card(1)))
    start!(game.workbench)
    advance!(game, 0.1)
    return nothing
end

record(game) = Wonderwerk.puzzle_record(game, 1)

# The ball of this puzzle falls beside the basket.
missing_puzzle() = small_puzzle(; ball_x=500)

crowned_puzzle() = Puzzle(
    "T",
    "G";
    fixed=[Floor(6), Ball(100, 300, 18), Basket(100, 12, 110, 70)],
    bonus=Wonderwerk.Bonus("Use no parts"; most_parts=0),
)

function shouldKeepEachPuzzlesProgressInAFileNamedAfterIt()
    #given
    folder = mktempdir()

    #when
    solve_small_puzzle!(game_with(small_puzzle(; title="Into the basket!"), folder))

    #then
    @test isfile(joinpath(folder, "test", "into-the-basket.txt"))
    return nothing
end

function shouldCountRunsAndTimeWhileNotSolved()
    #given
    game = game_with(missing_puzzle(), "")
    click!(game, middle_of(puzzle_card(1)))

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
    game = game_with(small_puzzle(), "")

    #when
    solve_small_puzzle!(game)

    #then
    @test record(game).runs_to_solve == 1
    @test record(game).seconds_to_solve ≈ 4.0
    return nothing
end

function shouldNoteRunsAndTimeItTookToEarnTheCrown()
    #given
    game = game_with(crowned_puzzle(), "")

    #when
    solve_small_puzzle!(game)

    #then
    @test Wonderwerk.has_crown(game, 1)
    @test record(game).runs_to_crown == 1
    @test record(game).seconds_to_crown ≈ 4.0
    return nothing
end

function shouldRememberStatsNextTime()
    #given
    folder = mktempdir()
    solve_small_puzzle!(game_with(small_puzzle(), folder))

    #when
    game = game_with(small_puzzle(), folder)

    #then
    @test is_done(game, 1)
    @test record(game).runs == 1
    @test record(game).seconds_to_solve ≈ 4.0
    return nothing
end

function shouldIgnoreAPuzzleFileThatWasChangedByHand()
    #given
    folder = mktempdir()
    game_with(missing_puzzle(), folder) |> try_small_puzzle!
    file = joinpath(folder, "test", "t.txt")
    write(file, replace(read(file, String), "solved no" => "solved yes"))

    #when
    game = game_with(missing_puzzle(), folder)

    #then
    @test !is_done(game, 1)
    @test record(game).runs == 0
    return nothing
end

function shouldStartAfreshWhenThePuzzleChanged()
    #given
    folder = mktempdir()
    solve_small_puzzle!(game_with(small_puzzle(), folder))

    #when
    game = game_with(small_puzzle(; ball_x=101), folder)

    #then
    @test !is_done(game, 1)
    @test record(game).runs == 0
    return nothing
end

function shouldKeepProgressWhenThePuzzleIsRenamed()
    #given
    folder = mktempdir()
    solve_small_puzzle!(game_with(small_puzzle(; title="Into the basket"), folder))

    #when
    game = game_with(small_puzzle(; title="Lost marbles"), folder)

    #then
    @test is_done(game, 1)
    @test !isfile(joinpath(folder, "test", "into-the-basket.txt"))
    return nothing
end

function shouldKeepProgressWhenTheAdventureIsRenamed()
    #given
    folder = mktempdir()
    solve_small_puzzle!(game_with(small_puzzle(), folder))

    #when
    game = Game(Adventure("Oupa's workshop", [small_puzzle()]); folder)

    #then
    @test is_done(game, 1)
    @test isfile(joinpath(folder, "oupas-workshop", "t.txt"))
    @test !isdir(joinpath(folder, "test"))
    return nothing
end

function shouldMoveOldProgressFilesIntoPuzzleFiles()
    #given
    folder = mktempdir()
    puzzle = crowned_puzzle()
    write(joinpath(folder, "solved"), puzzle_hash(puzzle) * " T\n")
    write(joinpath(folder, "starred"), Wonderwerk.bonus_hash(puzzle) * " T\n")
    write(joinpath(folder, "crowned"), "0123456789abcdef Other\n")

    #when
    game = game_with(puzzle, folder)

    #then
    @test is_done(game, 1)
    @test Wonderwerk.has_crown(game, 1)
    @test isfile(joinpath(folder, "test", "t.txt"))
    @test !any(isfile(joinpath(folder, name)) for name in ("solved", "starred", "crowned", "tried"))
    return nothing
end

function shouldShowDifficultyOnlyOncePuzzleIsTried()
    #given
    game = Game(three_small_puzzles())
    before = Wonderwerk.shows_difficulty(game, 1)

    #when
    try_small_puzzle!(game)

    #then
    @test !before
    @test Wonderwerk.shows_difficulty(game, 1)
    @test !Wonderwerk.shows_difficulty(game, 2)
    return nothing
end

function shouldSayWhatTheDialIsWhenPointedAt()
    #given
    game = Game(three_small_puzzles())
    try_small_puzzle!(game)
    Wonderwerk.choose_puzzle!(game)
    dial = Wonderwerk.icon_spot(puzzle_card(game, 1), 1)

    #when
    words = tooltip(game, dial)

    #then
    @test startswith(words, "How hard this puzzle is: ")
    return nothing
end

function shouldCountAdventureSolvedOnceEveryPuzzleIs()
    #given
    game = Game(three_small_puzzles())
    records = game.records[1:2]

    #when
    foreach(record -> record.solved = true, records)
    partly = Wonderwerk.is_adventure_solved(game)
    game.records[3].solved = true

    #then
    @test !partly
    @test Wonderwerk.is_adventure_solved(game)
    return nothing
end

function shouldCountAdventureCrownedOnceEveryBonusIsMet()
    #given
    game = Game(Adventure("Test", [crowned_puzzle(), small_puzzle(; title="No bonus")]))
    before = Wonderwerk.is_adventure_crowned(game)

    #when
    game.records[1].crowned = true

    #then
    @test !before
    @test Wonderwerk.is_adventure_crowned(game)
    @test !Wonderwerk.is_adventure_crowned(Game(three_small_puzzles()))
    return nothing
end

function shouldRememberTriedPuzzleNextTime()
    #given
    folder = mktempdir()
    try_small_puzzle!(game_with(small_puzzle(), folder))

    #when
    game = game_with(small_puzzle(), folder)

    #then
    @test Wonderwerk.shows_difficulty(game, 1)
    return nothing
end

function shouldRememberSolvedPuzzleNextTime()
    #given
    folder = joinpath(mktempdir(), "not", "there", "yet")
    game = game_with(small_puzzle(), folder)
    @test !is_done(game, 1)

    #when
    solve_small_puzzle!(game)

    #then
    @test is_done(game_with(small_puzzle(), folder), 1)
    return nothing
end

function shouldAskToPlayChangedPuzzleAgain()
    #given
    folder = mktempdir()
    solve_small_puzzle!(game_with(small_puzzle(), folder))

    #when
    game = game_with(small_puzzle(; ball_x=101), folder)

    #then
    @test !is_done(game, 1)
    return nothing
end

function shouldRememberPuzzlesThatWereSolvedBefore()
    #given
    folder = mktempdir()
    first_one, second_one = small_puzzle(), small_puzzle(; title="U", ball_x=101)
    solve_small_puzzle!(game_with(first_one, folder))

    #when
    solve_small_puzzle!(game_with(second_one, folder))

    #then
    @test is_done(game_with(first_one, folder), 1)
    @test is_done(game_with(second_one, folder), 1)
    return nothing
end

function shouldStillPlayWhenProgressCannotBeSaved()
    #given
    blocked = joinpath(mktempdir(), "file")
    write(blocked, "in the way")
    game = game_with(small_puzzle(), blocked)

    #when
    solve_small_puzzle!(game)

    #then
    @test is_done(game, 1)
    @test read(blocked, String) == "in the way"
    return nothing
end

progress_tests = [
    shouldKeepProgressWhenThePuzzleIsRenamed,
    shouldKeepProgressWhenTheAdventureIsRenamed,
    shouldKeepHashWhenOnlyWordsChange,
    shouldChangeHashWhenPuzzleChanges,
    shouldRememberSolvedPuzzleNextTime,
    shouldShowDifficultyOnlyOncePuzzleIsTried,
    shouldSayWhatTheDialIsWhenPointedAt,
    shouldCountAdventureSolvedOnceEveryPuzzleIs,
    shouldCountAdventureCrownedOnceEveryBonusIsMet,
    shouldKeepEachPuzzlesProgressInAFileNamedAfterIt,
    shouldCountRunsAndTimeWhileNotSolved,
    shouldNoteRunsAndTimeItTookToSolve,
    shouldNoteRunsAndTimeItTookToEarnTheCrown,
    shouldRememberStatsNextTime,
    shouldStartAfreshWhenThePuzzleChanged,
    shouldIgnoreAPuzzleFileThatWasChangedByHand,
    shouldMoveOldProgressFilesIntoPuzzleFiles,
    shouldRememberTriedPuzzleNextTime,
    shouldAskToPlayChangedPuzzleAgain,
    shouldRememberPuzzlesThatWereSolvedBefore,
    shouldStillPlayWhenProgressCannotBeSaved,
]
