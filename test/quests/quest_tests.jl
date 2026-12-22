# Drafts are still being made.
quests_of_every_campaign() = [quest for campaign in campaigns() for quest in campaign.quests if !quest.is_draft]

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

# Dropping a brick from far higher up is another way, though it is the same brick.
function shouldAcceptSolutionsThatPlaceTheSamePartsFarApart()
    #given
    quest = drop_quest(; solutions=[move_ramp(Point(120, 300)), move_ramp(Point(420, 300))])

    #when
    found = problems(quest)

    #then
    @test !mentions(found, "alike")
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

function shouldRejectQuestWhoseBallStartsInsideAPlank()
    #given
    quest = Quest("Test", "Goal"; fixed=[Floor(6), Ramp(300, 200, 0, 200), Ball(300, 205, 12)])

    #when
    found = problems(quest)

    #then
    @test mentions(found, "the ball at (300, 205) starts inside another part")
    return nothing
end

function shouldAcceptBrickThatStartsRestingOnTheFloor()
    #given
    quest = Quest("Test", "Goal"; fixed=[Floor(6), Brick(300, 26, 0)])

    #when
    found = problems(quest)

    #then
    @test !mentions(found, "starts inside")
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

function shouldMeasureWiggleRoomOfFewerThanFivePixels()
    #given
    quest = Quest(
        "Test",
        "Catch the ball";
        fixed=[Floor(6), Basket(300, 12, 110, 70)],
        inventory=["ball" => Ball(0, 0, 18)],
    )
    drop_at(x) = Solution("Drop", [Step(TAKE, "ball"; to=Point(x, 300))])

    #then
    @test wiggle_room(quest, drop_at(300); most=2) == 2
    @test wiggle_room(quest, drop_at(500); most=2) == 0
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
    @test game.workbench.quest.title == first(campaigns()).quests[1].title

    #when
    Wonderwerk.carry_out!(game.workbench, first(game.workbench.quest.solutions))
    start!(game.workbench)
    advance!(game, 12.0)

    #then
    @test is_done(game, 1)

    #when
    click!(game, middle_of(NEXT_BUTTON))

    #then
    @test game.workbench.quest.title == first(campaigns()).quests[2].title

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

quest_with_ramp_of(line) = read_quest("""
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
    material(line) = only(quest_with_ramp_of(line).fixed.ramps).material

    #then
    @test material("") == WOOD
    @test material("material = \"wood\"") == WOOD
    @test material("material = \"steel\"") == STEEL
    @test_throws "unknown material" material("material = \"cheese\"")
    return nothing
end

# Who solved a quest before there was steel keeps it solved.
function shouldOnlyChangeHashForSteel()
    #given
    wooden, steel = quest_with_ramp_of(""), quest_with_ramp_of("material = \"steel\"")

    #then
    @test quest_hash(wooden) == "7f9840877b1f1ee1"
    @test quest_hash(steel) != quest_hash(wooden)
    return nothing
end

function shouldKeepWhatAnEarlierQuestUnlocked()
    #given
    turning, speeding, resizing = Wonderwerk.TURNING, Wonderwerk.SPEEDING, Wonderwerk.RESIZING
    quests = [Quest("$k", "G"; controls=[turning]) for k in 1:4]
    unlocks = [Wonderwerk.Control[], [speeding], [resizing, turning], Wonderwerk.Control[]]

    #when
    unlocked = Wonderwerk.with_unlocks(quests, unlocks)

    #then
    @test [Set(quest.controls) for quest in unlocked] == [
        Set([turning]),
        Set([turning, speeding]),
        Set([turning, speeding, resizing]),
        Set([turning, speeding, resizing]),
    ]
    @test all(allunique(quest.controls) for quest in unlocked)
    return nothing
end

# Otherwise the player gets a part that cannot be put back where it was.
function shouldRejectQuestThatStartsWithOverlappingParts()
    #given
    quest = Quest("T", "G"; fixed=[Floor(6)], movable=["brick" => Brick(300, 16, 0)])

    #then
    @test mentions(problems(quest), "overlap")
    return nothing
end

# A campaign of three quests, of which the second can also be zoomed.
function campaign_with(unlocks; b="")
    return mktempdir() do folder
        write(joinpath(folder, "campaign.toml"), "title = \"C\"\n[unlocks]\n" * unlocks)
        for (name, more) in ("a" => "", "b" => "controls = [\"zooming\"]\n" * b, "c" => "")
            write(joinpath(folder, name * ".toml"), "title = \"$name\"\ngoal = \"G\"\n" * more)
        end
        Wonderwerk.read_campaign(folder)
    end
end

# Once zooming has been shown, every later quest may be looked at closely.
function shouldLetEveryQuestFromTheFirstZoomingOneOnZoom()
    #given
    quests = first(campaigns()).quests

    #when
    first_zoom = findfirst(quest -> Wonderwerk.ZOOMING in quest.controls, quests)

    #then
    @test first_zoom !== nothing
    @test all(quest -> Wonderwerk.ZOOMING in quest.controls, quests[first_zoom:end])
    return nothing
end

# Progress and play logs are kept in a file named after the quest.
function shouldNameEveryQuestOfACampaignDifferently()
    #given
    for campaign in campaigns()
        #when
        names = [Wonderwerk.slug(quest.title) for quest in campaign.quests]

        #then
        @test allunique(names)
    end
    return nothing
end

function shouldUnlockWhatTheCampaignFileSays()
    #given
    unlocks = "a = [\"turning\"]\nc = [\"inventory\", \"speeding\"]\n"

    #when
    campaign = campaign_with(unlocks)

    #then
    @test [Set(quest.controls) for quest in campaign.quests] == [
        Set([Wonderwerk.TURNING]),
        Set([Wonderwerk.TURNING, Wonderwerk.ZOOMING]),
        Set([Wonderwerk.TURNING, Wonderwerk.INVENTORY, Wonderwerk.SPEEDING]),
    ]
    return nothing
end

function shouldAskLessWiggleRoomFromWhereTheCampaignSays()
    #given
    settings = "b = [\"precision\"]\n"

    #when
    campaign = campaign_with(settings)

    #then
    @test Wonderwerk.needed_wiggle_room.(campaign.quests) == [10, 5, 5]
    return nothing
end

function shouldLetQuestAskLessWiggleRoomThanItsCampaign()
    #given
    settings = "a = [\"precision\"]\n"

    #when
    campaign = campaign_with(settings; b="wiggle_room = 2\n")

    #then
    @test Wonderwerk.needed_wiggle_room.(campaign.quests) == [5, 2, 5]
    return nothing
end

function shouldRejectCampaignThatUnlocksForAnUnknownQuest()
    @test_throws "no quest" campaign_with("typo = [\"turning\"]\n")
    return nothing
end

quest_tests = [
    shouldAskLessWiggleRoomFromWhereTheCampaignSays,
    shouldLetQuestAskLessWiggleRoomThanItsCampaign,
    shouldMeasureWiggleRoomOfFewerThanFivePixels,
    shouldLetEveryQuestFromTheFirstZoomingOneOnZoom,
    shouldNameEveryQuestOfACampaignDifferently,
    shouldUnlockWhatTheCampaignFileSays,
    shouldRejectCampaignThatUnlocksForAnUnknownQuest,
    shouldKeepWhatAnEarlierQuestUnlocked,
    shouldRejectQuestThatStartsWithOverlappingParts,
    shouldReadMaterialOfRamp,
    shouldOnlyChangeHashForSteel,
    shouldFinishEveryQuestEventually,
    shouldExplainZoomingInQuestWithLargeWorld,
    shouldOpenQuestThatFillsTheWindow,
    shouldReadSizeOfTheWorld,
    shouldStateTheGoalOfEveryQuest,
    shouldFindNoProblemsInAnyQuest,
    shouldRejectQuestWithOnlyOneSolution,
    shouldRejectSolutionsThatOnlyDifferInPosition,
    shouldAcceptSolutionsThatPlaceTheSamePartsFarApart,
    shouldRejectSolutionThatDoesNotSolve,
    shouldRejectSolutionWithPartThePlayerDoesNotHave,
    shouldRejectSolutionThatPlacesPartOutsideTheBoard,
    shouldRejectQuestThatSolvesItself,
    shouldRejectQuestWhoseBallStartsInsideAPlank,
    shouldAcceptBrickThatStartsRestingOnTheFloor,
    shouldMeasureHowForgivingSolutionIs,
    shouldReadQuestFromText,
    shouldRefuseUnknownKindOfPart,
    shouldPickQuestAndGoToTheNextOne,
]
