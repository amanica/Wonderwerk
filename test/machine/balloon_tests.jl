function shouldLetBalloonRise()
    #given
    machine = Machine([Floor(6), Balloon(200, 100, 20)])

    #when
    advance!(machine, 1.0)

    #then
    @test [balloon.y > 300 for balloon in balloons(machine)] == [true]
    return nothing
end

# The plank rises to the right, so the balloon slides right along its underside.
function shouldSlideBalloonUpAlongTheUndersideOfASlopingPlank()
    #given
    machine = Machine([Ramp(400, 400, 0.3, 400), Balloon(300, 300, 20)])

    #when
    advance!(machine, 3.0)

    #then
    @test [balloon.x > 500 for balloon in balloons(machine)] == [true]
    return nothing
end

function shouldSolveWhenBalloonRisesThroughTheOpening()
    for (opening_x, expected) in ((200, true), (600, false))
        #given
        machine = Machine([Balloon(200, 100, 20), Opening(opening_x, 500, 80)])

        #when
        advance!(machine, 3.0)

        #then
        @test is_solved(machine) == expected
    end
    return nothing
end

function shouldPopBalloonOnSpikes()
    #given
    machine = Machine([Balloon(200, 100, 20), Spikes(200, 400, 200), Opening(200, 600, 80)])

    #when
    advance!(machine, 3.0)

    #then
    @test popped(machine) == 1
    @test isempty(balloons(machine))
    @test !is_solved(machine)
    return nothing
end

function shouldSoundLikeAPopWhenABalloonPops()
    #given
    machine = Machine([Balloon(200, 100, 20), Spikes(200, 400, 200)])

    #when
    advance!(machine, 3.0)

    #then
    @test count(==(POP), take_sounds!(machine)) == 1
    return nothing
end

function shouldPopBalloonThatAFallingBrickSquashesAgainstTheFloor()
    #given
    machine = Machine([Floor(6), Balloon(300, 46, 20), Brick(300, 200, 0)])

    #when
    advance!(machine, 2.0)

    #then
    @test popped(machine) == 1
    return nothing
end

function shouldNotPopBalloonThatAFallingBrickHitsInTheAir()
    #given
    machine = Machine([Balloon(300, 100, 20), Brick(300, 500, 0)])

    #when
    advance!(machine, 2.0)

    #then
    @test popped(machine) == 0
    return nothing
end

function shouldNotPopBalloonThatAFallingBrickHitsFromTheSide()
    #given
    machine = Machine([Balloon(300, 100, 20), Brick(345, 500, 0)])

    #when
    advance!(machine, 2.0)

    #then
    @test popped(machine) == 0
    return nothing
end

function shouldPopBalloonThatAVeryHardBlowHitsInTheAir()
    #given
    machine = Machine([Balloon(300, 100, 20), Brick(300, 3000, 0)])

    #when
    advance!(machine, 3.0)

    #then
    @test popped(machine) == 1
    return nothing
end

function shouldPopBalloonThatBricksPressDown()
    #given
    bricks = [Brick(300, 120 + 40k, 0) for k in 0:2]
    machine = Machine([Floor(6), Balloon(300, 80, 20), bricks...])

    #when
    advance!(machine, 2.0)

    #then
    @test popped(machine) == 1
    return nothing
end

function shouldNotPopBalloonThatRisesAgainstAPlank()
    #given
    machine = Machine([Ramp(300, 400, 0.0, 400), Balloon(300, 100, 20)])

    #when
    advance!(machine, 3.0)

    #then
    @test popped(machine) == 0
    return nothing
end

function shouldLetBrickLandOnSpikes()
    #given
    machine = Machine([Spikes(300, 200, 200), Brick(300, 300, 0)])

    #when
    advance!(machine, 2.0)

    #then
    brick = only(machine.parts.bricks)
    @test brick.y ≈ 200 + Wonderwerk.BRICK_HEIGHT / 2 atol = 2
    return nothing
end

function shouldReadBalloonOpeningAndSpikesFromPuzzleFile()
    #given
    part(kind, size) = Wonderwerk.read_part(Wonderwerk.read_toml("kind = \"$kind\"\nat = [100, 200]\n$size\n"))

    #when
    balloon = part("balloon", "radius = 20")
    opening = part("opening", "width = 80")
    spikes = part("spikes", "length = 200")

    #then
    @test (balloon.x, balloon.y, balloon.radius) == (100, 200, 20)
    @test (opening.x, opening.y, opening.width) == (100, 200, 80)
    @test (spikes.x, spikes.y, spikes.length) == (100, 200, 200)
    return nothing
end

function shouldNotFinishWhileABalloonRises()
    #given
    workbench = Workbench([Floor(6), Balloon(200, 100, 20)])
    start!(workbench)

    #when
    advance!(workbench, 1.0)

    #then
    @test !Wonderwerk.is_finished(workbench)
    return nothing
end

balloon_tests = [
    shouldNotFinishWhileABalloonRises,
    shouldLetBalloonRise,
    shouldSlideBalloonUpAlongTheUndersideOfASlopingPlank,
    shouldSolveWhenBalloonRisesThroughTheOpening,
    shouldPopBalloonOnSpikes,
    shouldSoundLikeAPopWhenABalloonPops,
    shouldPopBalloonThatAFallingBrickSquashesAgainstTheFloor,
    shouldNotPopBalloonThatAFallingBrickHitsInTheAir,
    shouldNotPopBalloonThatAFallingBrickHitsFromTheSide,
    shouldPopBalloonThatAVeryHardBlowHitsInTheAir,
    shouldPopBalloonThatBricksPressDown,
    shouldNotPopBalloonThatRisesAgainstAPlank,
    shouldLetBrickLandOnSpikes,
    shouldReadBalloonOpeningAndSpikesFromPuzzleFile,
]
