function shouldBeSolvedWhenBallLandsInBasket()
    machine = Machine([Floor(600), Basket(300, 588, 110, 70), Ball(300, 200, 18)])
    @test !is_solved(machine)

    advance!(machine, 3.0)

    @test is_solved(machine)
    return nothing
end

function shouldNotBeSolvedWhenBallMissesBasket()
    machine = Machine([Floor(600), Basket(300, 588, 110, 70), Ball(500, 200, 18)])

    advance!(machine, 3.0)

    @test !is_solved(machine)
    return nothing
end

function shouldKnockWhenBallHitsFloor()
    machine = Machine([Floor(500), Ball(100, 200, 18)])
    advance!(machine, 0.2)
    @test isempty(take_sounds!(machine))

    advance!(machine, 1.0)

    @test KNOCK in take_sounds!(machine)
    @test isempty(take_sounds!(machine))
    return nothing
end

function shouldChimeOnceWhenSolved()
    machine = Machine([Floor(600), Basket(300, 588, 110, 70), Ball(300, 200, 18)])

    advance!(machine, 5.0)

    @test count(==(CHIME), take_sounds!(machine)) == 1
    return nothing
end

function shouldOnlySolveFirstPuzzleAfterMovingTheRamp()
    untouched = Machine(first_puzzle())
    parts = first_puzzle()
    ramp = only(p for p in parts if p isa Ramp)
    ramp.x -= 60
    ramp.y -= 60
    solution = Machine(parts)

    advance!(untouched, 10.0)
    advance!(solution, 10.0)

    @test !is_solved(untouched)
    @test is_solved(solution)
    return nothing
end

puzzle_tests = [
    shouldBeSolvedWhenBallLandsInBasket,
    shouldNotBeSolvedWhenBallMissesBasket,
    shouldKnockWhenBallHitsFloor,
    shouldChimeOnceWhenSolved,
    shouldOnlySolveFirstPuzzleAfterMovingTheRamp,
]
