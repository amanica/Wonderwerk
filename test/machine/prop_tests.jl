using Wonderwerk: Prop, outlines, owned_pictures

toolbox(; is_solid) = Prop(300, 0, 120, 60, "oupas-workshop/toolbox", is_solid)

function shouldReadAPropFromThePuzzleFile()
    #given
    text = """
        title = "Props"
        goal = "G"

        [[fixed]]
        kind = "prop"
        picture = "toolbox"
        at = [300, 0]
        width = 120
        height = 60
        solid = true

        [[fixed]]
        kind = "prop"
        picture = "clock"
        at = [500, 300]
        width = 40
        height = 40
        """

    #when
    props = Wonderwerk.read_puzzle(text).fixed.props

    #then
    @test props == [Prop(300, 0, 120, 60, "toolbox", true), Prop(500, 300, 40, 40, "clock", false)]
    return nothing
end

function shouldStopABallOnASolidProp()
    #given
    machine = Machine([Floor(0), toolbox(; is_solid=true), Ball(300, 300, 18)])

    #when
    advance!(machine, 2.0)

    #then
    @test only(balls(machine)).y ≈ 60 + 18 atol = 3
    return nothing
end

function shouldLetABallFallPastAPropThatIsNotSolid()
    #given
    machine = Machine([Floor(0), toolbox(; is_solid=false), Ball(300, 300, 18)])

    #when
    advance!(machine, 2.0)

    #then
    @test only(balls(machine)).y < 30
    return nothing
end

# A part placed into a solid prop slides out of it, as out of any fixed part.
function shouldKeepPartsOutOfASolidPropOnly()
    #then
    @test !isempty(outlines(toolbox(; is_solid=true)))
    @test isempty(outlines(toolbox(; is_solid=false)))
    return nothing
end

function shouldFindAPropWithoutItsPicture()
    #given
    puzzle = Puzzle("Props", "G"; fixed=[Floor(0), Prop(300, 0, 120, 60, "oupas-workshop/nowhere", false)])

    #then
    @test "there is no prop picture named \"oupas-workshop/nowhere\"" in problems(puzzle)
    return nothing
end

function shouldNameAPropsPictureAfterItsAdventure()
    #given
    puzzle = Puzzle("Props", "G"; fixed=[Floor(0), Prop(300, 0, 120, 60, "toolbox", true)])

    #when
    owned = owned_pictures(puzzle, "oupas-workshop")

    #then
    @test only(owned.fixed.props).picture == "oupas-workshop/toolbox"
    return nothing
end

# A prop that is not solid changes nothing in the puzzle, so it keeps the player's progress.
function shouldChangeThePuzzleOnlyWithASolidProp()
    #given
    plain = Puzzle("Props", "G"; fixed=[Floor(0)])
    with(is_solid) = Puzzle("Props", "G"; fixed=[Floor(0), toolbox(; is_solid)])

    #then
    @test puzzle_hash(with(false)) == puzzle_hash(plain)
    @test puzzle_hash(with(true)) != puzzle_hash(plain)
    return nothing
end

function shouldCarryTheWorkshopProps()
    #then
    for name in ("toolbox", "crate", "glasses")
        @test haskey(Wonderwerk.PROP_PICTURES, "oupas-workshop/$name")
    end
    return nothing
end

function prop_tests()
    @testset "props" begin
        shouldReadAPropFromThePuzzleFile()
        shouldStopABallOnASolidProp()
        shouldLetABallFallPastAPropThatIsNotSolid()
        shouldKeepPartsOutOfASolidPropOnly()
        shouldFindAPropWithoutItsPicture()
        shouldNameAPropsPictureAfterItsAdventure()
        shouldChangeThePuzzleOnlyWithASolidProp()
        shouldCarryTheWorkshopProps()
    end
    return nothing
end
