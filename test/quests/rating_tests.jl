drop_into_basket(solutions...; world=Wonderwerk.USUAL_WORLD) = Quest(
    "Drop",
    "Catch the ball";
    world,
    fixed=[Floor(6), Basket(300, 12, 110, 70)],
    inventory=["ball" => Ball(0, 0, 18), "ramp" => Ramp(0, 0, 0, 100), "brick" => Brick(0, 0, 0, 80)],
    solutions=collect(solutions),
)
take(names...) = Solution("Take", [Step(TAKE, name; to=Point(300, 300)) for name in names])

function shouldRateQuestThatNeedsMorePartsAsHarder()
    #given
    one_part = drop_into_basket(take("ball"), take("ramp"))
    three_parts = drop_into_basket(take("ball", "ramp", "brick"), take("brick", "ramp", "ball"))

    #when
    easy, hard = difficulty(one_part), difficulty(three_parts)

    #then
    @test hard > easy
    return nothing
end

function shouldRateQuestThatNeedsMorePrecisionAsHarder()
    #given
    quest = drop_into_basket(take("ball"), take("ramp"))
    precise = Wonderwerk.with_wiggle_room(quest, Wonderwerk.PRECISE_WIGGLE_ROOM)

    #when
    easy, hard = difficulty(quest), difficulty(precise)

    #then
    @test hard > easy
    return nothing
end

function shouldRateQuestThatNeedsMoreThanUsualPrecisionAsHarder()
    #given
    quest = drop_into_basket(take("ball"), take("ramp"))
    precise = Wonderwerk.with_wiggle_room(quest, Wonderwerk.PRECISE_WIGGLE_ROOM)
    finicky = Wonderwerk.with_wiggle_room(quest, 2)

    #when
    easier, harder = difficulty(precise), difficulty(finicky)

    #then
    @test harder > easier
    return nothing
end

function shouldRateQuestWithLongerChainReactionAsHarder()
    #given
    short = drop_into_basket(take("ball"), take("ramp"))
    chain = [Seesaw(500, 100, 0, 200), Brick(400, 300, 0, 80), Ball(600, 300, 12), Balloon(200, 100, 20)]
    long = Quest(
        short.title,
        short.goal;
        fixed=[Floor(6), Basket(300, 12, 110, 70), chain...],
        inventory=[named.name => named.part for named in short.inventory],
        solutions=short.solutions,
    )

    #when
    easy, hard = difficulty(short), difficulty(long)

    #then
    @test hard > easy
    return nothing
end

function shouldRateEveryQuestFromZeroToHundredPercent()
    #given
    quests = [quest for campaign in campaigns() for quest in campaign.quests]

    #when
    ratings = difficulty.(quests)

    #then
    @test all(rating -> 0 <= rating <= 100, ratings)
    return nothing
end

function shouldFindQuestThatIsEasierThanTheOneBefore()
    #given
    easy = drop_into_basket(take("ball"), take("ramp"))
    hard = Wonderwerk.with_wiggle_room(drop_into_basket(take("ball", "ramp", "brick"), take("brick", "ramp")), 5)
    campaign = Campaign("Test", [hard, easy])

    #when
    found = out_of_order(campaign)

    #then
    @test length(found) == 1
    @test occursin("Drop", only(found))
    return nothing
end

function shouldNotComplainAboutQuestsThatGetHarder()
    #given
    easy = drop_into_basket(take("ball"), take("ramp"))
    hard = Wonderwerk.with_wiggle_room(drop_into_basket(take("ball", "ramp", "brick"), take("brick", "ramp")), 5)

    #when
    found = out_of_order(Campaign("Test", [easy, hard]))

    #then
    @test isempty(found)
    return nothing
end

# Only a warning: the order is a judgement, and the rating a rough guide to it.
function shouldWarnAboutQuestsOutOfOrder()
    #given
    for campaign in campaigns()
        #when
        found = out_of_order(campaign)

        #then
        foreach(problem -> @warn(problem), found)
        @test found isa Vector{String}
    end
    return nothing
end

function shouldRateQuestInBiggerWorldAsHarder()
    #given
    usual = drop_into_basket(take("ball"), take("ramp"))
    big = drop_into_basket(take("ball"), take("ramp"); world=Point(2100, 1200))

    #when
    easy, hard = difficulty(usual), difficulty(big)

    #then
    @test hard > easy
    return nothing
end

function shouldPointDialNeedleFromLeftForEasyToRightForHard()
    #when
    angles = Wonderwerk.needle_angle.([0.0, 50.0, 100.0, 120.0])

    #then
    @test angles ≈ [pi, pi / 2, 0.0, 0.0]
    return nothing
end

function shouldSayHowHardInAWordOrTwo()
    #then
    @test Wonderwerk.difficulty_words.([5.0, 30.0, 50.0, 70.0, 95.0]) ==
          ["easy", "not too hard", "tricky", "hard", "super hard"]
    return nothing
end

rating_tests = [
    shouldSayHowHardInAWordOrTwo,
    shouldPointDialNeedleFromLeftForEasyToRightForHard,
    shouldRateQuestInBiggerWorldAsHarder,
    shouldRateQuestThatNeedsMorePartsAsHarder,
    shouldRateQuestThatNeedsMorePrecisionAsHarder,
    shouldRateQuestThatNeedsMoreThanUsualPrecisionAsHarder,
    shouldRateQuestWithLongerChainReactionAsHarder,
    shouldRateEveryQuestFromZeroToHundredPercent,
    shouldFindQuestThatIsEasierThanTheOneBefore,
    shouldNotComplainAboutQuestsThatGetHarder,
    shouldWarnAboutQuestsOutOfOrder,
]
