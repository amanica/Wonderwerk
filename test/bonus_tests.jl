# The ball falls straight into the basket, so any part may be placed far away from it.

using Wonderwerk: Bonus, has_earned_bonus, has_crown, open_puzzle!, middle, crown_burst

bonus_puzzle(bonus; basket_x=100) = Puzzle(
    "T",
    "G";
    fixed=[Floor(6), Ball(100, 300, 18), Basket(basket_x, 12, 110, 70)],
    movable=["plank" => Ramp(700, 500, 0, 100)],
    inventory=["ramp $k" => Ramp(0, 0, 0, 100) for k in 1:2],
    bonus,
)

function place_ramps!(workbench, count)
    for k in 1:count
        take!(workbench, 1, Point(400, 100 * k))
        release!(workbench)
    end
    return nothing
end

function play_for!(workbench, seconds)
    start!(workbench)
    advance!(workbench, seconds)
    return nothing
end

function shouldEarnBonusWithFewParts()
    #given
    for (placed, most_parts, expected) in ((0, 1, true), (1, 1, true), (2, 1, false), (2, 2, true))
        workbench = Workbench(bonus_puzzle(Bonus("Few"; most_parts)))
        place_ramps!(workbench, placed)

        #when
        play_for!(workbench, 4.0)

        #then
        @test is_solved(workbench)
        @test has_earned_bonus(workbench) == expected
    end
    return nothing
end

# Only a part that is not where it began counts.
function shouldCountChangedPartsForBonus()
    #given
    for (to, expected) in ((Point(700, 400), false), (Point(700, 500), true))
        workbench = Workbench(bonus_puzzle(Bonus("None"; most_parts=0)))
        grab!(workbench, Point(700, 500))
        drag!(workbench, Point(600, 450))
        drag!(workbench, to)
        release!(workbench)

        #when
        play_for!(workbench, 4.0)

        #then
        @test has_earned_bonus(workbench) == expected
    end
    return nothing
end

# The ball falls past (100, 150). A brick falls past (400, 150), but could simply be dropped there.
function shouldEarnBonusWhenABallTouchesTheStar()
    #given
    for (crown, expected) in ((Point(100, 150), true), (Point(400, 150), false), (Point(250, 150), false))
        puzzle = bonus_puzzle(Bonus("Crown"; crown))
        workbench = Workbench(Puzzle(
            "T", "G"; fixed=[Floor(6), Ball(100, 300, 18), Basket(100, 12, 110, 70), Brick(400, 300, 0)],
            bonus=puzzle.bonus,
        ))

        #when
        play_for!(workbench, 4.0)

        #then
        @test is_solved(workbench)
        @test has_earned_bonus(workbench) == expected
    end
    return nothing
end

# Only where a brick can get, such as high up, where it has to be dropped from.
function shouldEarnBonusWhenABrickTouchesACrownForBricks()
    #given
    for (crown, expected) in ((Point(400, 150), true), (Point(100, 150), false))
        workbench = Workbench(Puzzle(
            "T", "G"; fixed=[Floor(6), Ball(100, 300, 18), Basket(100, 12, 110, 70), Brick(400, 300, 0)],
            bonus=Bonus("Crown"; crown, is_for_bricks=true),
        ))

        #when
        play_for!(workbench, 4.0)

        #then
        @test is_solved(workbench)
        @test has_earned_bonus(workbench) == expected
    end
    return nothing
end

# A bigger crown is easier to see from afar, and to touch.
function shouldEarnBonusWhenABallTouchesABiggerCrown()
    #given
    for (crown_size, expected) in ((10.0, false), (60.0, true))
        workbench = Workbench(Puzzle(
            "T", "G"; fixed=[Floor(6), Ball(100, 300, 18), Basket(100, 12, 110, 70)],
            bonus=Bonus("Crown"; crown=Point(160, 150), crown_size),
        ))

        #when
        play_for!(workbench, 4.0)

        #then
        @test is_solved(workbench)
        @test has_earned_bonus(workbench) == expected
    end
    return nothing
end

# Otherwise a part placed against the crown would touch it without moving.
function shouldKeepPartsAwayFromTheStar()
    #given
    crown = Point(400, 300)
    for to in (crown, crown + Point(0, 12))
        workbench = Workbench(bonus_puzzle(Bonus("Crown"; crown)))

        #when
        take!(workbench, 1, to)
        release!(workbench)

        #then
        placed = only(named.part for named in workbench.placed if named.name == "ramp 1")
        @test distance(middle(placed), crown) > 20
        @test !Wonderwerk.overlaps_crown(workbench, placed)
    end
    return nothing
end

# The high brick breaks on the steel before the ball lands in the basket; the low one lies on it already.
function shouldEarnBonusByBreakingBricks()
    #given
    steel = Ramp(400, 20, 0, 200, Wonderwerk.STEEL)
    for (height, expected) in ((400, true), (47, false))
        workbench = Workbench(Puzzle(
            "T",
            "G";
            fixed=[Floor(6), Ball(100, 580, 18), Basket(100, 12, 110, 70), steel],
            movable=["brick" => Brick(400, height, 0)],
            bonus=Bonus("Break"; broken_bricks=1),
        ))

        #when
        play_for!(workbench, 4.0)

        #then
        @test is_solved(workbench)
        @test has_earned_bonus(workbench) == expected
    end
    return nothing
end

function shouldCountBrokenBricksBesideACrownThatLightsWhenEnoughBroke()
    #given
    steel = Ramp(400, 20, 0, 200, Wonderwerk.STEEL)
    for (bonus, crown) in ((Bonus("Break"; broken_bricks=1), true), (nothing, nothing))
        workbench = Workbench(Puzzle(
            "T",
            "G";
            fixed=[Floor(6), Ball(100, 580, 18), Basket(100, 12, 110, 70), steel],
            movable=["brick" => Brick(400, 400, 0)],
            bonus,
        ))
        start!(workbench)
        before = (Wonderwerk.broken_count(workbench), Wonderwerk.broken_crown(workbench))

        #when
        advance!(workbench, 4.0)

        #then
        @test before == (nothing, bonus === nothing ? nothing : false)
        @test Wonderwerk.broken_count(workbench) == 1
        @test Wonderwerk.broken_crown(workbench) === crown
    end
    return nothing
end

function shouldNotEarnBonusWithoutSolvingOrWithoutOne()
    #given
    unsolved = Workbench(bonus_puzzle(Bonus("Any"); basket_x=500))
    without = Workbench(bonus_puzzle(nothing))

    #when
    play_for!(unsolved, 4.0)
    play_for!(without, 4.0)

    #then
    @test !has_earned_bonus(unsolved)
    @test is_solved(without)
    @test !has_earned_bonus(without)
    return nothing
end

game_for(puzzle, folder="") = Game(Adventure("Test", [puzzle]); folder)

function play_bonus!(game, placed)
    open_puzzle!(game, 1)
    place_ramps!(game.workbench, placed)
    start!(game.workbench)
    advance!(game, 4.0)
    return nothing
end

function shouldStillEarnStarAfterSolvingWithoutIt()
    #given
    game = game_for(bonus_puzzle(Bonus("Few"; most_parts=1)))

    #when
    play_bonus!(game, 2)

    #then
    @test is_done(game, 1)
    @test !has_crown(game, 1)

    #when
    play_bonus!(game, 1)

    #then
    @test has_crown(game, 1)

    #when
    play_bonus!(game, 2)

    #then
    @test has_crown(game, 1)
    return nothing
end

function shouldRememberStarNextTime()
    #given
    folder = mktempdir()
    puzzle = bonus_puzzle(Bonus("Few"; most_parts=1))
    play_bonus!(game_for(puzzle, folder), 0)

    #when
    again = game_for(puzzle, folder)
    harder = game_for(bonus_puzzle(Bonus("Fewer"; most_parts=0)), folder)

    #then
    @test has_crown(again, 1)
    @test is_done(harder, 1)
    @test !has_crown(harder, 1)
    return nothing
end

function shouldReadBonusFromPuzzleFile()
    #given
    bonus = """
        [bonus]
        goal = "Touch the crown"
        most_parts = 2
        crown = [300, 250]
        """

    #then
    @test puzzle_with(""; extra=bonus).bonus == Bonus("Touch the crown"; most_parts=2, crown=Point(300, 250))
    @test puzzle_with(""; extra="[bonus]\ngoal = \"Break\"\nbroken_bricks = 2").bonus ==
          Bonus("Break"; broken_bricks=2)
    @test puzzle_with(""; extra="[bonus]\ngoal = \"High\"\ncrown = [1, 2]\ncrown_for = \"brick\"").bonus ==
          Bonus("High"; crown=Point(1, 2), is_for_bricks=true)
    @test puzzle_with(""; extra="[bonus]\ngoal = \"Big\"\ncrown = [1, 2]\ncrown_size = 30").bonus ==
          Bonus("Big"; crown=Point(1, 2), crown_size=30.0)
    @test puzzle_with("").bonus === nothing
    return nothing
end

# Of two solutions that both work, one meets a fair bonus goal.
function shouldRejectBonusThatNoSolutionOrEverySolutionEarns()
    #given
    solutions = [
        Solution("One", [Step(TAKE, "ramp 1"; to=Point(400, 100))]),
        Solution("Two", [Step(TAKE, "ramp $k"; to=Point(400, 100 * k)) for k in 1:2]),
    ]
    puzzle(bonus) = Puzzle(
        "T",
        "G";
        fixed=[Floor(6), Ball(100, 300, 18), Basket(100, 12, 110, 70)],
        inventory=["ramp $k" => Ramp(0, 0, 0, 100) for k in 1:2],
        solutions,
        bonus,
    )
    mentions_bonus(most_parts) = mentions(problems(puzzle(Bonus("B"; most_parts))), "bonus")

    #then
    @test mentions_bonus(0)
    @test !mentions_bonus(1)
    @test mentions_bonus(2)
    return nothing
end

function shouldGiveEveryPuzzleABonus()
    #given
    puzzles = puzzles_of_every_adventure()

    #then
    @test [puzzle.title for puzzle in puzzles if puzzle.bonus === nothing] == String[]
    return nothing
end

function shouldDimTheInventoryCrownOnceTooManyPartsAreUsed()
    #given
    workbench = Workbench(bonus_puzzle(Bonus("Few"; most_parts=1)))
    lit() = Wonderwerk.inventory_crown(workbench)
    at_start = lit()

    #when
    take!(workbench, 1, Point(400, 100))
    release!(workbench)
    with_one = lit()
    take!(workbench, 1, Point(400, 200))
    release!(workbench)

    #then
    @test at_start === true
    @test with_one === true
    @test lit() === false
    return nothing
end

function shouldShowNoInventoryCrownWhenTheGoalDoesNotCountParts()
    #given
    with_crown = Workbench(bonus_puzzle(Bonus("Touch"; crown=Point(100, 150))))
    without = Workbench(bonus_puzzle(nothing))

    #then
    @test Wonderwerk.inventory_crown(with_crown) === nothing
    @test Wonderwerk.inventory_crown(without) === nothing
    return nothing
end

# The sizes of the crown on the screen, frame by frame, after a run with this many parts.
function crown_burst_sizes(placed)
    game = game_for(bonus_puzzle(Bonus("Few"; most_parts=1)))
    play_bonus!(game, placed)
    sizes = Float64[]
    for _ in 1:240
        advance!(game, 1 / 60)
        push!(sizes, crown_burst(game))
    end
    return game, sizes
end

function shouldGrowCrownOutOfTheScreenWhenTheBonusIsEarned()
    #given
    game, sizes = crown_burst_sizes(1)
    growing = filter(>(0), sizes)

    #then
    @test first(sizes) > 0
    @test issorted(growing)
    @test maximum(growing) > distance(game.window, Point(0, 0)) / 2
    @test last(sizes) == 0
    return nothing
end

function shouldShowNoCrownWithoutTheBonus()
    #given
    game, sizes = crown_burst_sizes(2)

    #then
    @test is_done(game, 1)
    @test all(==(0), sizes)
    return nothing
end

bonus_tests = [
    shouldEarnBonusWithFewParts,
    shouldCountChangedPartsForBonus,
    shouldEarnBonusWhenABallTouchesTheStar,
    shouldEarnBonusWhenABrickTouchesACrownForBricks,
    shouldEarnBonusWhenABallTouchesABiggerCrown,
    shouldKeepPartsAwayFromTheStar,
    shouldEarnBonusByBreakingBricks,
    shouldCountBrokenBricksBesideACrownThatLightsWhenEnoughBroke,
    shouldNotEarnBonusWithoutSolvingOrWithoutOne,
    shouldStillEarnStarAfterSolvingWithoutIt,
    shouldRememberStarNextTime,
    shouldReadBonusFromPuzzleFile,
    shouldRejectBonusThatNoSolutionOrEverySolutionEarns,
    shouldGiveEveryPuzzleABonus,
    shouldDimTheInventoryCrownOnceTooManyPartsAreUsed,
    shouldShowNoInventoryCrownWhenTheGoalDoesNotCountParts,
    shouldGrowCrownOutOfTheScreenWhenTheBonusIsEarned,
    shouldShowNoCrownWithoutTheBonus,
]
