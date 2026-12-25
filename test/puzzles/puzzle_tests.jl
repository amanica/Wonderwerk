# Drafts are still being made.
puzzles_of_every_adventure() = [puzzle for adventure in adventures() for puzzle in adventure.puzzles if !puzzle.is_draft]

function shouldStateTheGoalOfEveryPuzzle()
    #given
    puzzles = puzzles_of_every_adventure()

    #when
    goals = [puzzle.goal for puzzle in puzzles]

    #then
    @test !any(isempty, goals)
    return nothing
end

# Each puzzle has two different solutions that a player can reach and that work.
function shouldFindNoProblemsInAnyPuzzle()
    #given
    for puzzle in puzzles_of_every_adventure()
        #when
        found = problems(puzzle)

        #then
        @test (puzzle.title => found) == (puzzle.title => String[])
    end
    return nothing
end

drop_puzzle(; solutions, basket_x=300) = Puzzle(
    "Test",
    "Catch the ball";
    fixed=[Floor(6), Ball(100, 500, 18), Basket(basket_x, 12, 110, 70), Ramp(700, 500, 0, 100)],
    movable=["ramp" => Ramp(500, 300, deg2rad(-30), 200)],
    solutions,
)
move_ramp(to) = Solution("Move", [Step(MOVE, "ramp"; to)])
mentions(found, words) = any(problem -> occursin(words, problem), found)

function shouldRejectPuzzleWithOnlyOneSolution()
    #given
    puzzle = drop_puzzle(; solutions=[move_ramp(Point(120, 300))])

    #when
    found = problems(puzzle)

    #then
    @test mentions(found, "two solutions")
    return nothing
end

function shouldRejectSolutionsThatOnlyDifferInPosition()
    #given
    puzzle = drop_puzzle(; solutions=[move_ramp(Point(120, 300)), move_ramp(Point(130, 290))])

    #when
    found = problems(puzzle)

    #then
    @test mentions(found, "alike")
    return nothing
end

# Dropping a brick from far higher up is another way, though it is the same brick.
function shouldAcceptSolutionsThatPlaceTheSamePartsFarApart()
    #given
    puzzle = drop_puzzle(; solutions=[move_ramp(Point(120, 300)), move_ramp(Point(420, 300))])

    #when
    found = problems(puzzle)

    #then
    @test !mentions(found, "alike")
    return nothing
end

function shouldRejectSolutionThatDoesNotSolve()
    #given
    puzzle = drop_puzzle(; solutions=[move_ramp(Point(700, 200))])

    #when
    found = problems(puzzle)

    #then
    @test mentions(found, "does not solve")
    return nothing
end

function shouldRejectSolutionWithPartThePlayerDoesNotHave()
    #given
    cheat = Solution("Cheat", [Step(TAKE, "rocket"; to=Point(100, 300))])
    puzzle = drop_puzzle(; solutions=[cheat])

    #when
    found = problems(puzzle)

    #then
    @test mentions(found, "cannot be reached")
    return nothing
end

function shouldRejectSolutionThatPlacesPartOutsideTheBoard()
    #given
    puzzle = drop_puzzle(; solutions=[move_ramp(Point(2000, 300))])

    #when
    found = problems(puzzle)

    #then
    @test mentions(found, "cannot be reached")
    return nothing
end

function shouldRejectPuzzleWhoseBallStartsInsideAPlank()
    #given
    puzzle = Puzzle("Test", "Goal"; fixed=[Floor(6), Ramp(300, 200, 0, 200), Ball(300, 205, 12)])

    #when
    found = problems(puzzle)

    #then
    @test mentions(found, "the ball at (300, 205) starts inside another part")
    return nothing
end

function shouldAcceptBrickThatStartsRestingOnTheFloor()
    #given
    puzzle = Puzzle("Test", "Goal"; fixed=[Floor(6), Brick(300, 26, 0)])

    #when
    found = problems(puzzle)

    #then
    @test !mentions(found, "starts inside")
    return nothing
end

function shouldRejectPuzzleThatSolvesItself()
    #given
    puzzle = drop_puzzle(; solutions=Solution[], basket_x=100)

    #when
    found = problems(puzzle)

    #then
    @test mentions(found, "solves itself")
    return nothing
end

# A ball dropped in the middle of a basket has more room than one dropped near its side.
function shouldMeasureHowForgivingSolutionIs()
    #given
    puzzle = Puzzle(
        "Test",
        "Catch the ball";
        fixed=[Floor(6), Basket(300, 12, 110, 70)],
        inventory=["ball" => Ball(0, 0, 18)],
    )
    drop_at(x) = Solution("Drop", [Step(TAKE, "ball"; to=Point(x, 300))])

    #then
    @test wiggle_room(puzzle, drop_at(300)) > wiggle_room(puzzle, drop_at(325)) > 0
    @test wiggle_room(puzzle, drop_at(500)) == 0
    return nothing
end

function shouldMeasureWiggleRoomOfFewerThanFivePixels()
    #given
    puzzle = Puzzle(
        "Test",
        "Catch the ball";
        fixed=[Floor(6), Basket(300, 12, 110, 70)],
        inventory=["ball" => Ball(0, 0, 18)],
    )
    drop_at(x) = Solution("Drop", [Step(TAKE, "ball"; to=Point(x, 300))])

    #then
    @test wiggle_room(puzzle, drop_at(300); most=2) == 2
    @test wiggle_room(puzzle, drop_at(500); most=2) == 0
    return nothing
end

function shouldReadPuzzleFromText()
    #given
    text = """
        title = "T"
        goal = "G"
        [[fixed]]
        kind = "floor"
        height = 500
        [[inventory]]
        name = "r"
        kind = "ramp"
        angle = 30
        length = 100
        [[solution]]
        title = "S"
        steps = [{ take = "r", to = [1, 2] }, { turn = "r", anticlockwise = 2 }]
        """

    #when
    puzzle = read_puzzle(text)

    #then
    @test only(puzzle.fixed.floors).height == 500
    @test only(puzzle.inventory).part.angle ≈ deg2rad(30)
    @test [step.kind for step in only(puzzle.solutions).steps] == [TAKE, TURN]
    @test last(only(puzzle.solutions).steps).turns == -2
    return nothing
end

function shouldRefuseUnknownKindOfPart()
    #given
    text = "title='T'\ngoal='G'\n[[fixed]]\nkind='dragon'"

    #when #then
    @test_throws "unknown kind" read_puzzle(text)
    return nothing
end

function shouldPickPuzzleAndGoToTheNextOne()
    #given
    game = Game()
    @test is_choosing(game)

    #when
    click!(game, middle_of(puzzle_card(1)))

    #then
    @test !is_choosing(game)
    @test game.workbench.puzzle.title == first(adventures()).puzzles[1].title

    #when
    Wonderwerk.carry_out!(game.workbench, first(game.workbench.puzzle.solutions))
    start!(game.workbench)
    advance!(game, 12.0)

    #then
    @test is_done(game, 1)

    #when
    click!(game, middle_of(NEXT_BUTTON))

    #then
    @test game.workbench.puzzle.title == first(adventures()).puzzles[2].title

    #when
    click!(game, middle_of(CLOSE_BUTTON))

    #then
    @test is_choosing(game)
    return nothing
end

function shouldReadSizeOfTheWorld()
    #given
    text = "title='T'\ngoal='G'\nworld=[2000, 1200]"

    #when
    puzzle = read_puzzle(text)

    #then
    @test puzzle.world == Point(2000, 1200)
    return nothing
end

function shouldExplainZoomingInPuzzleWithLargeWorld()
    #given
    puzzles = puzzles_of_every_adventure()

    #when
    explaining = filter(q -> any(h -> occursin("Ctrl", h.text), q.hints), puzzles)

    #then
    @test !isempty(explaining)
    @test all(puzzle -> puzzle.world.x > 900 && puzzle.world.y > 600, explaining)
    return nothing
end

function shouldOpenPuzzleThatFillsTheWindow()
    #given
    game = Game()
    resize!(game, 1890, 1052)

    #when
    click!(game, middle_of(puzzle_card(1)))

    #then
    view = game.workbench.view
    @test to_screen(view, view.world).y ≈ 0 atol = 1e-6
    return nothing
end

function shouldFinishEveryPuzzleEventually()
    #given
    for puzzle in puzzles_of_every_adventure()
        workbench = Workbench(puzzle)
        start!(workbench)

        #when
        advance!(workbench, 40.0)

        #then
        @test (puzzle.title => is_finished(workbench)) == (puzzle.title => true)
    end
    return nothing
end

puzzle_with_ramp_of(line) = read_puzzle("""
    title = "T"
    goal = "G"
    [[fixed]]
    kind = "ramp"
    at = [300, 400]
    length = 200
    $line
    """)

function shouldReadMaterialOfRamp()
    #given
    material(line) = only(puzzle_with_ramp_of(line).fixed.ramps).material

    #then
    @test material("") == WOOD
    @test material("material = \"wood\"") == WOOD
    @test material("material = \"steel\"") == STEEL
    @test_throws "unknown material" material("material = \"cheese\"")
    return nothing
end

# Who solved a puzzle before there was steel keeps it solved.
function shouldOnlyChangeHashForSteel()
    #given
    wooden, steel = puzzle_with_ramp_of(""), puzzle_with_ramp_of("material = \"steel\"")

    #then
    @test puzzle_hash(wooden) == "7f9840877b1f1ee1"
    @test puzzle_hash(steel) != puzzle_hash(wooden)
    return nothing
end

function shouldKeepWhatAnEarlierPuzzleUnlocked()
    #given
    turning, speeding, resizing = Wonderwerk.TURNING, Wonderwerk.SPEEDING, Wonderwerk.RESIZING
    puzzles = [Puzzle("$k", "G"; controls=[turning]) for k in 1:4]
    unlocks = [Wonderwerk.Control[], [speeding], [resizing, turning], Wonderwerk.Control[]]

    #when
    unlocked = Wonderwerk.with_unlocks(puzzles, unlocks)

    #then
    @test [Set(puzzle.controls) for puzzle in unlocked] == [
        Set([turning]),
        Set([turning, speeding]),
        Set([turning, speeding, resizing]),
        Set([turning, speeding, resizing]),
    ]
    @test all(allunique(puzzle.controls) for puzzle in unlocked)
    return nothing
end

# Otherwise the player gets a part that cannot be put back where it was.
function shouldRejectPuzzleThatStartsWithOverlappingParts()
    #given
    puzzle = Puzzle("T", "G"; fixed=[Floor(6)], movable=["brick" => Brick(300, 16, 0)])

    #then
    @test mentions(problems(puzzle), "overlap")
    return nothing
end

# An adventure of three puzzles, of which the second can also be zoomed.
function adventure_with(unlocks; b="")
    return mktempdir() do folder
        write(joinpath(folder, "adventure.toml"), "title = \"C\"\n[unlocks]\n" * unlocks)
        for (name, more) in ("a" => "", "b" => "controls = [\"zooming\"]\n" * b, "c" => "")
            write(joinpath(folder, name * ".toml"), "title = \"$name\"\ngoal = \"G\"\n" * more)
        end
        Wonderwerk.read_adventure(folder)
    end
end

# Once zooming has been shown, every later puzzle may be looked at closely.
function shouldLetEveryPuzzleFromTheFirstZoomingOneOnZoom()
    #given
    puzzles = first(adventures()).puzzles

    #when
    first_zoom = findfirst(puzzle -> Wonderwerk.ZOOMING in puzzle.controls, puzzles)

    #then
    @test first_zoom !== nothing
    @test all(puzzle -> Wonderwerk.ZOOMING in puzzle.controls, puzzles[first_zoom:end])
    return nothing
end

# Progress and play logs are kept in a file named after the puzzle.
function shouldNameEveryPuzzleOfAAdventureDifferently()
    #given
    for adventure in adventures()
        #when
        names = [Wonderwerk.slug(puzzle.title) for puzzle in adventure.puzzles]

        #then
        @test allunique(names)
    end
    return nothing
end

function shouldUnlockWhatTheAdventureFileSays()
    #given
    unlocks = "a = [\"turning\"]\nc = [\"inventory\", \"speeding\"]\n"

    #when
    adventure = adventure_with(unlocks)

    #then
    @test [Set(puzzle.controls) for puzzle in adventure.puzzles] == [
        Set([Wonderwerk.TURNING]),
        Set([Wonderwerk.TURNING, Wonderwerk.ZOOMING]),
        Set([Wonderwerk.TURNING, Wonderwerk.INVENTORY, Wonderwerk.SPEEDING]),
    ]
    return nothing
end

function shouldAskLessWiggleRoomFromWhereTheAdventureSays()
    #given
    settings = "b = [\"precision\"]\n"

    #when
    adventure = adventure_with(settings)

    #then
    @test Wonderwerk.needed_wiggle_room.(adventure.puzzles) == [10, 5, 5]
    return nothing
end

function shouldLetPuzzleAskLessWiggleRoomThanItsAdventure()
    #given
    settings = "a = [\"precision\"]\n"

    #when
    adventure = adventure_with(settings; b="wiggle_room = 2\n")

    #then
    @test Wonderwerk.needed_wiggle_room.(adventure.puzzles) == [5, 2, 5]
    return nothing
end

function shouldRejectAdventureThatUnlocksForAnUnknownPuzzle()
    @test_throws "no puzzle" adventure_with("typo = [\"turning\"]\n")
    return nothing
end

function shouldReadTheBackgroundFromThePuzzleFile()
    #given
    text = """
        title = "Behind"
        goal = "G"
        background = "workbench"
        """

    #when
    puzzle = Wonderwerk.read_puzzle(text)

    #then
    @test puzzle.background == "workbench"
    @test Wonderwerk.read_puzzle(replace(text, "background = \"workbench\"\n" => "")).background == ""
    return nothing
end

function shouldFindABackgroundThatIsNotThere()
    #given
    puzzle = Puzzle("Behind", "G"; background="nowhere")

    #then
    @test "there is no background picture named \"nowhere\"" in problems(puzzle)
    return nothing
end

function shouldCarryTheWorkshopBackgrounds()
    #then
    for name in ("workbench", "backyard", "attic")
        @test haskey(Wonderwerk.BACKGROUND_PICTURES, "oupas-workshop/$name")
    end
    return nothing
end

function shouldNameAPictureAfterTheAdventureThatOwnsIt()
    #then
    @test Wonderwerk.owned("oupas-workshop", "workbench") == "oupas-workshop/workbench"
    @test Wonderwerk.owned("kermis", "oupas-workshop/attic") == "oupas-workshop/attic"
    @test Wonderwerk.owned("oupas-workshop", "") == ""
    return nothing
end

# A changed drawing gets a new picture, so that an old one in the cache is never shown for it.
function shouldReadHowWideADrawingIs()
    #given
    folder = mktempdir()
    wide, plain = joinpath(folder, "wire.svg"), joinpath(folder, "plain.svg")
    write(wide, """<svg xmlns="http://www.w3.org/2000/svg" width="2000" height="80" viewBox="0 0 2000 80"><rect width="10" height="10"/></svg>""")
    write(plain, "<svg/>")

    #when
    widths = Wonderwerk.drawn_width.([wide, plain])

    #then
    @test widths == [2000, 0]
    return nothing
end

function shouldKeepAPictureForEachVersionOfADrawing()
    #given
    folder = mktempdir()
    svg = joinpath(folder, "attic.svg")
    write(svg, "<svg/>")
    before = Wonderwerk.cached_picture(svg, 1800)

    #when
    write(svg, "<svg></svg>")

    #then
    @test Wonderwerk.cached_picture(svg, 1800) != before
    @test Wonderwerk.cached_picture(svg, 64) != Wonderwerk.cached_picture(svg, 1800)
    @test startswith(basename(before), "attic-1800-")
    return nothing
end

function shouldNumberCopiesOfAPartInTheInventory()
    #given
    inventory = ["ramp 2" => Ramp(0, 0, 0, 160), "ramp 2" => Ramp(0, 0, 0, 160), "wedge" => Brick(0, 0, 0)]

    #when
    puzzle = Puzzle("T", "G"; fixed=[Floor(6)], inventory=inventory)

    #then
    @test [named.name for named in puzzle.inventory] == ["ramp 2 #1", "ramp 2 #2", "wedge"]
    return nothing
end

function shouldTakeACopyByTheNameOfThePartAsWellAsItsOwn()
    #given
    inventory = ["ramp 2" => Ramp(0, 0, 0, 160), "ramp 2" => Ramp(0, 0, 0, 160)]
    workbench = Workbench(Puzzle("T", "G"; fixed=[Floor(6)], inventory=inventory))

    #when
    taken = [
        Wonderwerk.carry_out!(workbench, Wonderwerk.Step(Wonderwerk.TAKE, "ramp 2"; to=Point(200, 300))),
        Wonderwerk.carry_out!(workbench, Wonderwerk.Step(Wonderwerk.TAKE, "ramp 2 #2"; to=Point(600, 300))),
    ]

    #then
    @test all(taken)
    @test [named.name for named in workbench.placed] == ["ramp 2 #1", "ramp 2 #2"]
    @test Wonderwerk.carry_out!(workbench, Wonderwerk.Step(Wonderwerk.TURN, "ramp 2 #1"; turns=1))
    @test workbench.placed[1].part.angle != 0 && workbench.placed[2].part.angle == 0
    return nothing
end

puzzle_tests = [
    shouldNumberCopiesOfAPartInTheInventory,
    shouldTakeACopyByTheNameOfThePartAsWellAsItsOwn,
    shouldAskLessWiggleRoomFromWhereTheAdventureSays,
    shouldLetPuzzleAskLessWiggleRoomThanItsAdventure,
    shouldMeasureWiggleRoomOfFewerThanFivePixels,
    shouldLetEveryPuzzleFromTheFirstZoomingOneOnZoom,
    shouldReadTheBackgroundFromThePuzzleFile,
    shouldFindABackgroundThatIsNotThere,
    shouldCarryTheWorkshopBackgrounds,
    shouldNameAPictureAfterTheAdventureThatOwnsIt,
    shouldKeepAPictureForEachVersionOfADrawing,
    shouldReadHowWideADrawingIs,
    shouldNameEveryPuzzleOfAAdventureDifferently,
    shouldUnlockWhatTheAdventureFileSays,
    shouldRejectAdventureThatUnlocksForAnUnknownPuzzle,
    shouldKeepWhatAnEarlierPuzzleUnlocked,
    shouldRejectPuzzleThatStartsWithOverlappingParts,
    shouldReadMaterialOfRamp,
    shouldOnlyChangeHashForSteel,
    shouldFinishEveryPuzzleEventually,
    shouldExplainZoomingInPuzzleWithLargeWorld,
    shouldOpenPuzzleThatFillsTheWindow,
    shouldReadSizeOfTheWorld,
    shouldStateTheGoalOfEveryPuzzle,
    shouldFindNoProblemsInAnyPuzzle,
    shouldRejectPuzzleWithOnlyOneSolution,
    shouldRejectSolutionsThatOnlyDifferInPosition,
    shouldAcceptSolutionsThatPlaceTheSamePartsFarApart,
    shouldRejectSolutionThatDoesNotSolve,
    shouldRejectSolutionWithPartThePlayerDoesNotHave,
    shouldRejectSolutionThatPlacesPartOutsideTheBoard,
    shouldRejectPuzzleThatSolvesItself,
    shouldRejectPuzzleWhoseBallStartsInsideAPlank,
    shouldAcceptBrickThatStartsRestingOnTheFloor,
    shouldMeasureHowForgivingSolutionIs,
    shouldReadPuzzleFromText,
    shouldRefuseUnknownKindOfPart,
    shouldPickPuzzleAndGoToTheNextOne,
]
