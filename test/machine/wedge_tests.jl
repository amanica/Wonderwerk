# A wedge is a brick cut from corner to corner: its slope rises to the right when it lies flat.

wedge(x, y, angle=0.0; length=Wonderwerk.BRICK_WIDTH) = Brick(x, y, angle, length, true)

function shouldReadAWedgeFromAPuzzleFile()
    #given
    text = "kind = \"wedge\"\nat = [100, 200]\nlength = 40\n"

    #when
    part = Wonderwerk.read_part(Wonderwerk.read_toml(text))

    #then
    @test part isa Brick && part.is_wedge
    @test (part.x, part.y, part.length) == (100, 200, 40)
    return nothing
end

function shouldLieStillOnTheFloorOnItsLongSide()
    #given
    machine = Machine([Floor(100), wedge(300, 125)])

    #when
    advance!(machine, 4.0)

    #then
    lying = only(bricks(machine))
    @test lying.is_wedge
    @test [lying.x, lying.y] ≈ [300, 120] atol = 1
    @test abs(lying.angle) < 0.01
    return nothing
end

function shouldLetABallRollDownItsSlope()
    #given
    machine = Machine([Floor(0), wedge(400, 20), Ball(430, 80, 10)])

    #when
    advance!(machine, 3.0)

    #then
    @test only(balls(machine)).x < 360
    return nothing
end

function shouldBeSolidOnlyBelowItsSlope()
    #given
    lying = wedge(300, 120)

    #when
    above_slope, below_slope = Point(275, 133), Point(325, 107)

    #then
    @test !Wonderwerk.touches(lying, above_slope)
    @test Wonderwerk.touches(lying, below_slope)
    @test Wonderwerk.touches(Brick(300, 120, 0), above_slope)
    return nothing
end

function shouldBreakIntoFewerPiecesThanAWholeBrick()
    #given
    falling(part) = Machine([Floor(0), part])
    whole, cut = falling(Brick(300, 800, 0)), falling(wedge(300, 800))

    #when
    advance!(whole, 4.0)
    advance!(cut, 4.0)

    #then
    @test isempty(bricks(cut))
    @test 0 < length(rubble(cut)) < length(rubble(whole))
    return nothing
end

function shouldTellAWedgeFromABrickInThePuzzleHash()
    #given
    with(part) = Puzzle("T", "G"; fixed=Part[Floor(0), part])

    #when
    hashes = Wonderwerk.puzzle_hash.([with(Brick(300, 20, 0)), with(wedge(300, 20))])

    #then
    @test hashes[1] != hashes[2]
    return nothing
end

function shouldKeepWedgesInTheirOwnInventoryBox()
    #given
    inventory = ["a" => Brick(0, 0, 0), "b" => wedge(0, 0), "c" => wedge(0, 0; length=40), "d" => wedge(0, 0)]
    workbench = Workbench(Puzzle("T", "G"; fixed=[Floor(6)], inventory))

    #when
    boxes = Wonderwerk.shown_boxes(workbench)

    #then
    @test [(box.part.is_wedge, box.part.length, box.count) for box in boxes] == [(false, 80, 1), (true, 80, 2), (true, 40, 1)]
    return nothing
end

wedge_tests = [
    shouldReadAWedgeFromAPuzzleFile,
    shouldLieStillOnTheFloorOnItsLongSide,
    shouldLetABallRollDownItsSlope,
    shouldBeSolidOnlyBelowItsSlope,
    shouldBreakIntoFewerPiecesThanAWholeBrick,
    shouldTellAWedgeFromABrickInThePuzzleHash,
    shouldKeepWedgesInTheirOwnInventoryBox,
]
