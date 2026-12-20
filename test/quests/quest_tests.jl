quests_of_every_campaign() = [quest for campaign in campaigns() for quest in campaign.quests]

function shouldStartWithTheTutorial()
    #when
    tutorial = first(campaigns())

    #then
    @test tutorial.title == "Tutorial"
    @test [quest.title for quest in tutorial.quests] == 
        ["Into the basket", "Bridge the gap", "The long way down"]
    return nothing
end

function shouldStateTheGoalOfEveryQuest()
    #given
    quests = quests_of_every_campaign()

    #when
    goals = [quest.goal for quest in quests]

    #then
    @test !any(isempty, goals)
    return nothing
end

# Each quest has two different solutions that a player can reach and that work.
function shouldFindNoProblemsInAnyQuest()
    #given
    for quest in quests_of_every_campaign()
        #when
        found = problems(quest)

        #then
        @test (quest.title => found) == (quest.title => String[])
    end
    return nothing
end

drop_quest(; solutions, basket_x=300) = Quest(
    "Test",
    "Catch the ball";
    fixed=[Floor(6), Ball(100, 500, 18), Basket(basket_x, 12, 110, 70), Ramp(700, 500, 0, 100)],
    movable=["ramp" => Ramp(500, 300, deg2rad(-30), 200)],
    solutions,
)
move_ramp(to) = Solution("Move", [Step(MOVE, "ramp"; to)])
mentions(found, words) = any(problem -> occursin(words, problem), found)

function shouldRejectQuestWithOnlyOneSolution()
    #given
    quest = drop_quest(; solutions=[move_ramp(Point(120, 300))])

    #when
    found = problems(quest)

    #then
    @test mentions(found, "two solutions")
    return nothing
end

function shouldRejectSolutionsThatOnlyDifferInPosition()
    #given
    quest = drop_quest(; solutions=[move_ramp(Point(120, 300)), move_ramp(Point(130, 290))])

    #when
    found = problems(quest)

    #then
    @test mentions(found, "alike")
    return nothing
end

function shouldRejectSolutionThatDoesNotSolve()
    #given
    quest = drop_quest(; solutions=[move_ramp(Point(700, 200))])

    #when
    found = problems(quest)

    #then
    @test mentions(found, "does not solve")
    return nothing
end

function shouldRejectSolutionWithPartThePlayerDoesNotHave()
    #given
    cheat = Solution("Cheat", [Step(TAKE, "rocket"; to=Point(100, 300))])
    quest = drop_quest(; solutions=[cheat])

    #when
    found = problems(quest)

    #then
    @test mentions(found, "cannot be reached")
    return nothing
end

function shouldRejectSolutionThatPlacesPartOutsideTheBoard()
    #given
    quest = drop_quest(; solutions=[move_ramp(Point(2000, 300))])

    #when
    found = problems(quest)

    #then
    @test mentions(found, "cannot be reached")
    return nothing
end

function shouldRejectQuestThatSolvesItself()
    #given
    quest = drop_quest(; solutions=Solution[], basket_x=100)

    #when
    found = problems(quest)

    #then
    @test mentions(found, "solves itself")
    return nothing
end

# A ball dropped in the middle of a basket has more room than one dropped near its side.
function shouldMeasureHowForgivingSolutionIs()
    #given
    quest = Quest(
        "Test",
        "Catch the ball";
        fixed=[Floor(6), Basket(300, 12, 110, 70)],
        inventory=["ball" => Ball(0, 0, 18)],
    )
    drop_at(x) = Solution("Drop", [Step(TAKE, "ball"; to=Point(x, 300))])

    #then
    @test wiggle_room(quest, drop_at(300)) > wiggle_room(quest, drop_at(325)) > 0
    @test wiggle_room(quest, drop_at(500)) == 0
    return nothing
end

function shouldReadQuestFromText()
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
    quest = read_quest(text)

    #then
    @test only(quest.fixed.floors).height == 500
    @test only(quest.inventory).part.angle ≈ deg2rad(30)
    @test [step.kind for step in only(quest.solutions).steps] == [TAKE, TURN]
    @test last(only(quest.solutions).steps).turns == -2
    return nothing
end

function shouldRefuseUnknownKindOfPart()
    #given
    text = "title='T'\ngoal='G'\n[[fixed]]\nkind='dragon'"

    #when #then
    @test_throws "unknown kind" read_quest(text)
    return nothing
end

function shouldPickQuestAndGoToTheNextOne()
    #given
    game = Game()
    @test is_choosing(game)

    #when
    click!(game, middle_of(quest_card(1)))

    #then
    @test !is_choosing(game)
    @test game.workbench.quest.title == "Into the basket"

    #when
    grab!(game.workbench, Point(480, 120))
    drag!(game.workbench, Point(380, 140))
    release!(game.workbench)
    start!(game.workbench)
    advance!(game, 12.0)

    #then
    @test is_done(game, 1)

    #when
    click!(game, middle_of(NEXT_BUTTON))

    #then
    @test game.workbench.quest.title == "Bridge the gap"

    #when
    click!(game, middle_of(QUESTS_BUTTON))

    #then
    @test is_choosing(game)
    return nothing
end

function shouldReadSizeOfTheWorld()
    #given
    text = "title='T'\ngoal='G'\nworld=[2000, 1200]"

    #when
    quest = read_quest(text)

    #then
    @test quest.world == Point(2000, 1200)
    return nothing
end

function shouldExplainZoomingInQuestWithLargeWorld()
    #given
    quests = quests_of_every_campaign()

    #when
    explaining = filter(q -> any(h -> occursin("Ctrl", h.text), q.hints), quests)

    #then
    @test !isempty(explaining)
    @test all(quest -> quest.world.x > 900 && quest.world.y > 600, explaining)
    return nothing
end

function shouldOpenQuestThatFillsTheWindow()
    #given
    game = Game()
    resize!(game, 1890, 1052)

    #when
    click!(game, middle_of(quest_card(1)))

    #then
    view = game.workbench.view
    @test to_screen(view, view.world).y ≈ 0 atol = 1e-6
    return nothing
end

function shouldFinishEveryQuestEventually()
    #given
    for quest in quests_of_every_campaign()
        workbench = Workbench(quest)
        start!(workbench)

        #when
        advance!(workbench, 40.0)

        #then
        @test (quest.title => is_finished(workbench)) == (quest.title => true)
    end
    return nothing
end

quest_tests = [
    shouldFinishEveryQuestEventually,
    shouldExplainZoomingInQuestWithLargeWorld,
    shouldOpenQuestThatFillsTheWindow,
    shouldReadSizeOfTheWorld,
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
    shouldRefuseUnknownKindOfPart,
    shouldPickQuestAndGoToTheNextOne,
]
