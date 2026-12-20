quests_of_every_campaign() = [quest for campaign in campaigns() for quest in campaign.quests]

function shouldStartWithTheTutorial()
    tutorial = first(campaigns())

    @test tutorial.title == "Tutorial"
    @test [quest.title for quest in tutorial.quests] == ["Into the basket", "Bridge the gap"]
    return nothing
end

function shouldStateTheGoalOfEveryQuest()
    @test all(quest -> !isempty(quest.goal), quests_of_every_campaign())
    return nothing
end

# Each quest has two different solutions that a player can reach and that work.
function shouldFindNoProblemsInAnyQuest()
    for quest in quests_of_every_campaign()
        @test (quest.title => problems(quest)) == (quest.title => String[])
    end
    return nothing
end

drop_quest(; solutions, basket_x=300) = Quest(
    "Test",
    "Catch the ball";
    fixed=[Floor(594), Ball(100, 100, 18), Basket(basket_x, 588, 110, 70), Ramp(700, 100, 0, 100)],
    movable=["ramp" => Ramp(500, 300, deg2rad(30), 200)],
    solutions,
)
move_ramp(to) = Solution("Move", [Step(MOVE, "ramp"; to)])
complaint(quest, words) = any(problem -> occursin(words, problem), problems(quest))

function shouldRejectQuestWithOnlyOneSolution()
    @test complaint(drop_quest(; solutions=[move_ramp(Point(120, 300))]), "two solutions")
    return nothing
end

function shouldRejectSolutionsThatOnlyDifferInPosition()
    solutions = [move_ramp(Point(120, 300)), move_ramp(Point(130, 310))]
    @test complaint(drop_quest(; solutions), "alike")
    return nothing
end

function shouldRejectSolutionThatDoesNotSolve()
    @test complaint(drop_quest(; solutions=[move_ramp(Point(700, 400))]), "does not solve")
    return nothing
end

function shouldRejectSolutionWithPartThePlayerDoesNotHave()
    solutions = [Solution("Cheat", [Step(TAKE, "rocket"; to=Point(100, 300))])]
    @test complaint(drop_quest(; solutions), "cannot be reached")
    return nothing
end

function shouldRejectSolutionThatPlacesPartOutsideTheBoard()
    @test complaint(drop_quest(; solutions=[move_ramp(Point(2000, 300))]), "cannot be reached")
    return nothing
end

function shouldRejectQuestThatSolvesItself()
    @test complaint(drop_quest(; solutions=Solution[], basket_x=100), "solves itself")
    return nothing
end

# A ball dropped in the middle of a basket has more room than one dropped near its side.
function shouldMeasureHowForgivingSolutionIs()
    quest = Quest(
        "Test",
        "Catch the ball";
        fixed=[Floor(594), Basket(300, 588, 110, 70)],
        inventory=["ball" => Ball(0, 0, 18)],
    )
    drop_at(x) = Solution("Drop", [Step(TAKE, "ball"; to=Point(x, 300))])

    @test wiggle_room(quest, drop_at(300)) > wiggle_room(quest, drop_at(325)) > 0
    @test wiggle_room(quest, drop_at(500)) == 0
    return nothing
end

function shouldReadQuestFromText()
    quest = read_quest("""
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
        """)

    @test only(quest.fixed.floors).height == 500
    @test only(quest.inventory).part.angle ≈ deg2rad(30)
    @test [step.kind for step in only(quest.solutions).steps] == [TAKE, TURN]
    @test last(only(quest.solutions).steps).turns == -2
    @test_throws "unknown kind" read_quest("title='T'\ngoal='G'\n[[fixed]]\nkind='dragon'")
    return nothing
end

function shouldPickQuestAndGoToTheNextOne()
    game = Game()
    @test is_choosing(game)

    click!(game, middle_of(quest_card(1)))
    @test !is_choosing(game)
    @test game.workbench.quest.title == "Into the basket"

    grab!(game.workbench, Point(480, 480))
    drag!(game.workbench, Point(380, 460))
    release!(game.workbench)
    start!(game.workbench)
    advance!(game, 12.0)
    @test is_done(game, 1)

    click!(game, middle_of(NEXT_BUTTON))
    @test game.workbench.quest.title == "Bridge the gap"

    click!(game, middle_of(QUESTS_BUTTON))
    @test is_choosing(game)
    return nothing
end

quest_tests = [
    shouldStartWithTheTutorial,
    shouldStateTheGoalOfEveryQuest,
    shouldFindNoProblemsInAnyQuest,
    shouldRejectQuestWithOnlyOneSolution,
    shouldRejectSolutionsThatOnlyDifferInPosition,
    shouldRejectSolutionThatDoesNotSolve,
    shouldRejectSolutionWithPartThePlayerDoesNotHave,
    shouldRejectSolutionThatPlacesPartOutsideTheBoard,
    shouldRejectQuestThatSolvesItself,
    shouldMeasureHowForgivingSolutionIs,
    shouldReadQuestFromText,
    shouldPickQuestAndGoToTheNextOne,
]
