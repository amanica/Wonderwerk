using Wonderwerk: middle

# A brick to take and a ramp to move, beside a ball that falls straight into the basket.
logged_puzzle() = Puzzle(
    "Logged", "G";
    fixed=[Floor(6), Ball(100, 300, 18), Basket(100, 12, 110, 70)],
    movable=["ramp" => Ramp(500, 200, 0, 160)],
    inventory=["brick" => Brick(0, 0, 0)],
)

function logging_game()
    folder = joinpath(mktempdir(), "log")
    game = Game(Adventure("Test", [logged_puzzle()]); log_folder=folder)
    Wonderwerk.open_puzzle!(game, 1)
    return game, folder
end

function move_ramp!(workbench, to)
    grab!(workbench, middle(first(workbench.placed).part))
    workbench.press = nothing
    drag!(workbench, to)
    release!(workbench)
    return nothing
end

log_lines(folder) = readlines(joinpath(folder, only(readdir(folder))))

# What was done, without the time in front of it.
actions(folder) = [last(split(line, " "; limit=2)) for line in log_lines(folder)]

function shouldLogEachActionOnItsOwnLine()
    #given
    game, log = logging_game()

    #when
    take!(game.workbench, 1, Point(300, 100))
    release!(game.workbench)
    advance!(game, 0.05)
    turn!(game.workbench, last(game.workbench.placed), 2)
    advance!(game, 0.05)
    move_ramp!(game.workbench, Point(560, 260))
    advance!(game, 0.05)

    #then
    @test actions(log) == [
        "open", "take \"brick\" to [300, 100]", "turn \"brick\" clockwise 2", "move \"ramp\" to [560, 260]",
    ]
    return nothing
end

function shouldStartEachLineWithTheTime()
    #given
    game, log = logging_game()

    #when
    start!(game.workbench)
    advance!(game, 0.05)

    #then
    @test all(line -> occursin(r"^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d \w", line), log_lines(log))
    return nothing
end

function shouldLogEachPuzzleInAFileOfItsOwnForTheDay()
    #given
    folder = joinpath(mktempdir(), "log")
    puzzles = [Puzzle(title, "G"; fixed=[Floor(6), Ball(100, 300, 18)]) for title in ("The gate", "Far side")]
    game = Game(Adventure("Test", puzzles); log_folder=folder)
    today = Libc.strftime("%Y%m%d", time())

    #when
    Wonderwerk.open_puzzle!(game, 1)
    Wonderwerk.open_puzzle!(game, 2)

    #then
    @test sort(readdir(folder)) == ["$(today)-far-side.log", "$(today)-the-gate.log"]
    return nothing
end

function shouldLogPlayingSolvingAndResetting()
    #given
    game, log = logging_game()

    #when
    start!(game.workbench)
    advance!(game, 4.0)
    stop!(game.workbench)
    advance!(game, 0.05)

    #then
    @test filter(action -> !startswith(action, "where"), actions(log)) == ["open", "play", "solved", "reset"]
    return nothing
end

function shouldLogWhereEverythingIsWhenSolved()
    #given
    game, log = logging_game()
    take!(game.workbench, 1, Point(300, 100))
    release!(game.workbench)

    #when
    start!(game.workbench)
    advance!(game, 4.0)

    #then
    done = actions(log)
    at = findfirst(==("solved"), done)
    @test at !== nothing && occursin(r"^where ball 1 \[100, \d+\], brick 1 \[300, 2\d\] turned 0$", done[at + 1])
    return nothing
end

function shouldLogWhereEverythingWasWhenReset()
    #given
    game, log = logging_game()
    start!(game.workbench)
    advance!(game, 0.05)

    #when
    stop!(game.workbench)
    advance!(game, 0.05)

    #then
    done = actions(log)
    @test done[end - 1] == "reset" && occursin(r"^where ball 1 \[100, 29\d\]$", done[end])
    return nothing
end

function shouldLogPuttingAPartBack()
    #given
    game, log = logging_game()
    take!(game.workbench, 1, Point(300, 100))
    release!(game.workbench)
    advance!(game, 0.05)

    #when
    game.workbench.pointed = last(game.workbench.placed)
    put_back!(game.workbench)
    advance!(game, 0.05)

    #then
    @test last(actions(log)) == "put back \"brick\""
    return nothing
end

function shouldLogEachCopyOfAPartByItsNumber()
    #given
    puzzle = Puzzle("Logged", "G"; fixed=[Floor(6)], inventory=["brick" => Brick(0, 0, 0), "brick" => Brick(0, 0, 0)])
    game = Game(Adventure("Test", [puzzle]); log_folder=joinpath(mktempdir(), "log"))
    Wonderwerk.open_puzzle!(game, 1)
    log = game.log_folder

    #when
    for at in (Point(300, 100), Point(600, 100))
        take!(game.workbench, 1, at)
        release!(game.workbench)
        advance!(game, 0.05)
    end
    turn!(game.workbench, last(game.workbench.placed), 1)
    advance!(game, 0.05)
    advance!(game, 0.05)

    #then
    @test actions(log) ==
          ["open", "take \"brick #1\" to [300, 100]", "take \"brick #2\" to [600, 100]", "turn \"brick #2\" clockwise 1"]
    return nothing
end

function shouldNotLogAPartWhileItIsHeld()
    #given
    game, log = logging_game()
    grab!(game.workbench, middle(first(game.workbench.placed).part))
    game.workbench.press = nothing

    #when
    drag!(game.workbench, Point(540, 240))
    advance!(game, 0.05)

    #then
    @test actions(log) == ["open"]
    return nothing
end

function shouldLogClosingThePuzzle()
    #given
    game, log = logging_game()

    #when
    Wonderwerk.choose_puzzle!(game)

    #then
    @test actions(log) == ["open", "close"]
    return nothing
end

function shouldNotLogWithoutALogFile()
    #given
    game = Game(Adventure("Test", [logged_puzzle()]))
    Wonderwerk.open_puzzle!(game, 1)

    #when
    start!(game.workbench)
    advance!(game, 0.05)

    #then
    @test isempty(game.log_folder)
    @test is_running(game.workbench)
    return nothing
end

function play_log_tests()
    @testset "play log" begin
        shouldLogEachActionOnItsOwnLine()
        shouldStartEachLineWithTheTime()
        shouldLogEachPuzzleInAFileOfItsOwnForTheDay()
        shouldLogPlayingSolvingAndResetting()
        shouldLogWhereEverythingIsWhenSolved()
        shouldLogWhereEverythingWasWhenReset()
        shouldLogPuttingAPartBack()
        shouldLogEachCopyOfAPartByItsNumber()
        shouldNotLogAPartWhileItIsHeld()
        shouldLogClosingThePuzzle()
        shouldNotLogWithoutALogFile()
    end
    return nothing
end
