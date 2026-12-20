function shouldBeSolvedWhenBallLandsInBasket()
    #given
    machine = Machine([Floor(0), Basket(300, 12, 110, 70), Ball(300, 400, 18)])
    @test !is_solved(machine)

    #when
    advance!(machine, 3.0)

    #then
    @test is_solved(machine)
    return nothing
end

function shouldNotBeSolvedWhenBallMissesBasket()
    #given
    machine = Machine([Floor(0), Basket(300, 12, 110, 70), Ball(500, 400, 18)])

    #when
    advance!(machine, 3.0)

    #then
    @test !is_solved(machine)
    return nothing
end

function shouldKnockWhenBallHitsFloor()
    #given
    machine = Machine([Floor(100), Ball(100, 400, 18)])

    #when
    advance!(machine, 0.2)

    #then
    @test isempty(take_sounds!(machine))

    #when
    advance!(machine, 1.0)

    #then
    @test KNOCK in take_sounds!(machine)
    @test isempty(take_sounds!(machine))
    return nothing
end

function shouldChimeOnceWhenSolved()
    #given
    machine = Machine([Floor(0), Basket(300, 12, 110, 70), Ball(300, 400, 18)])

    #when
    advance!(machine, 5.0)

    #then
    @test count(==(CHIME), take_sounds!(machine)) == 1
    return nothing
end

function shouldOnlySolveFirstPuzzleAfterMovingTheRamp()
    #given
    untouched = Machine(first_puzzle())
    parts = first_puzzle()
    ramp = only(p for p in parts if p isa Ramp)
    ramp.x -= 60
    ramp.y += 60
    solution = Machine(parts)

    #when
    advance!(untouched, 10.0)
    advance!(solution, 10.0)

    #then
    @test !is_solved(untouched)
    @test is_solved(solution)
    return nothing
end

basket_tests = [
    shouldBeSolvedWhenBallLandsInBasket,
    shouldNotBeSolvedWhenBallMissesBasket,
    shouldKnockWhenBallHitsFloor,
    shouldChimeOnceWhenSolved,
    shouldOnlySolveFirstPuzzleAfterMovingTheRamp,
]
