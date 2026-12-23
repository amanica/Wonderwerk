using Wonderwerk: HINT_PATIENCE

const STEPS = ("moved" => "Move", "turned" => "Turn", "started" => "Play")

function game_with_hints()
    hints = join("[[hint]]\nuntil = \"$until\"\ntext = \"$text\"\n" for (until, text) in STEPS)
    return open_game(puzzle_with(""; extra=hints))
end

# Nobody touches anything, but the game goes on.
wait!(game, seconds) = foreach(_ -> advance!(game, FRAME), 1:round(Int, seconds / FRAME))

turn_ramp!(workbench) = turn!(workbench, Point(400, 300), 1)

function shouldShowAnotherHintAfterAWhileWithoutInput()
    #given
    game = game_with_hints()

    #when
    wait!(game, HINT_PATIENCE - 1)

    #then
    @test hint(game) == "Move"

    #when
    wait!(game, 2)
    shown = [hint(game)]
    for _ in 1:2
        wait!(game, HINT_PATIENCE)
        push!(shown, hint(game))
    end

    #then
    @test shown == ["Turn", "Play", "Move"]
    return nothing
end

function shouldKeepTheOtherHintWhenTheMouseMovesAgain()
    #given
    game = game_with_hints()
    wait!(game, HINT_PATIENCE + 1)

    #when
    Wonderwerk.sense_finger!(game.workbench, Point(300, 300), false)
    wait!(game, HINT_PATIENCE - 1)

    #then
    @test hint(game) == "Turn"

    #when
    wait!(game, 2)

    #then
    @test hint(game) == "Play"
    return nothing
end

function shouldNotSwitchHintsWhileThePlayerIsBusy()
    #given
    game = game_with_hints()

    #when
    for frame in 1:round(Int, 2 * HINT_PATIENCE / FRAME)
        Wonderwerk.sense_finger!(game.workbench, Point(300 + frame % 40, 300), false)
        advance!(game, FRAME)
    end

    #then
    @test hint(game) == "Move"
    return nothing
end

# Keys count too, not only the mouse.
function shouldWaitAgainAfterATurnWithTheKeys()
    #given
    game = game_with_hints()
    wait!(game, HINT_PATIENCE - 1)

    #when
    turn_ramp!(game.workbench)
    wait!(game, HINT_PATIENCE - 1)

    #then
    @test hint(game) == "Move"
    return nothing
end

function shouldGoBackToTheFirstOpenHintOnceTheOtherIsFollowed()
    #given
    game = game_with_hints()
    wait!(game, HINT_PATIENCE + 1)
    @test hint(game) == "Turn"

    #when
    turn_ramp!(game.workbench)

    #then
    @test hint(game) == "Move"

    #when
    wait!(game, HINT_PATIENCE + 1)

    #then
    @test hint(game) == "Play"
    return nothing
end

# Who watches the machine has nothing to do.
function shouldNotSwitchHintsWhileTheMachineMoves()
    #given
    game = open_game(tall_puzzle())
    Wonderwerk.carry_out!(game.workbench, first(game.workbench.puzzle.solutions))
    start!(game.workbench)
    before = hint(game)

    #when
    wait!(game, 1.5 * HINT_PATIENCE)

    #then
    @test is_running(game.workbench)
    @test !is_finished(game.workbench)
    @test hint(game) == before
    return nothing
end

function shouldRemindOfTheHintsWhenAllWereFollowed()
    #given
    game = game_with_hints()
    workbench = game.workbench
    grab!(workbench, Point(400, 300))
    drag!(workbench, Point(400, 400))
    release!(workbench)
    turn!(workbench, Point(400, 400), 1)
    start!(workbench)
    stop!(workbench)
    @test hint(game) == ""

    #when
    wait!(game, HINT_PATIENCE + 1)

    #then
    @test hint(game) == "Move"

    #when
    start!(workbench)

    #then
    @test hint(game) == ""
    return nothing
end

function shouldWaitAsLongAtFullSpeed()
    #given
    game = game_with_hints()
    set_speed!(game.workbench, 0.95)

    #when
    wait!(game, HINT_PATIENCE - 1)

    #then
    @test hint(game) == "Move"
    return nothing
end

function shouldKeepHintWithoutAnEndUntilThePuzzleIsSolved()
    #given
    hints = """
        [[hint]]
        text = "Stay"
        [[hint]]
        until = "moved"
        text = "Move"
        """
    workbench = Workbench(puzzle_with(""; extra=hints))

    #when
    foreach(done -> Wonderwerk.achieve!(workbench, done), instances(Wonderwerk.Progress))

    #then
    @test hint(workbench) == "Stay"
    return nothing
end

hint_tests = [
    shouldKeepHintWithoutAnEndUntilThePuzzleIsSolved,
    shouldShowAnotherHintAfterAWhileWithoutInput,
    shouldKeepTheOtherHintWhenTheMouseMovesAgain,
    shouldNotSwitchHintsWhileThePlayerIsBusy,
    shouldWaitAgainAfterATurnWithTheKeys,
    shouldGoBackToTheFirstOpenHintOnceTheOtherIsFollowed,
    shouldNotSwitchHintsWhileTheMachineMoves,
    shouldRemindOfTheHintsWhenAllWereFollowed,
    shouldWaitAsLongAtFullSpeed,
]
