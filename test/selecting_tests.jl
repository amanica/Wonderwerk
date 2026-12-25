using Wonderwerk: chosen, start_box!, TURN_STEP

# The ball at (100, 300) and the shelf at (500, 200) of the edited file, both selected.
function editor_with_two_chosen()
    editor = Editor(edited_file())
    grab!(editor, Point(100, 300))
    release!(editor)
    grab!(editor, Point(500, 200); is_adding=true)
    release!(editor)
    return editor
end
ball_of(editor) = editor.parts[2]
shelf_of(editor) = only(filter(edited -> edited.name == "shelf", editor.parts))

function shouldAddAPartToTheSelectionWithCtrl()
    #given
    editor = Editor(edited_file())
    grab!(editor, Point(100, 300))
    release!(editor)

    #when
    grab!(editor, Point(500, 200); is_adding=true)
    release!(editor)

    #then
    @test Set(chosen(editor)) == Set([ball_of(editor), shelf_of(editor)])
    return nothing
end

function shouldUnselectOnlyThatPartWithCtrl()
    #given
    editor = editor_with_two_chosen()

    #when
    grab!(editor, Point(100, 300); is_adding=true)
    release!(editor)

    #then
    @test chosen(editor) == [shelf_of(editor)]
    return nothing
end

function shouldSelectOnlyAnotherPartClickedWithoutCtrl()
    #given
    editor = editor_with_two_chosen()

    #when
    grab!(editor, Point(100, 30))
    release!(editor)

    #then
    @test length(chosen(editor)) == 1
    @test only(chosen(editor)).part isa Wonderwerk.Basket
    return nothing
end

function shouldSelectNothingWhenEmptySpaceIsClicked()
    #given
    editor = editor_with_two_chosen()

    #when
    grab!(editor, Point(300, 500))
    release!(editor)

    #then
    @test isempty(chosen(editor))
    return nothing
end

function shouldSelectEverythingTheBoxTouches()
    #given
    editor = Editor(edited_file())

    #when
    start_box!(editor, Point(110, 150))
    drag!(editor, Point(430, 290))
    release!(editor)

    #then
    @test Set(chosen(editor)) == Set([ball_of(editor), shelf_of(editor)])
    @test editor.box === nothing
    return nothing
end

function shouldMoveTheSelectionTogether()
    #given
    editor = editor_with_two_chosen()

    #when
    grab!(editor, Point(100, 300))
    drag!(editor, Point(150, 320))
    release!(editor)

    #then
    @test middle(ball_of(editor).part) == Point(150, 320)
    @test middle(shelf_of(editor).part) == Point(550, 220)
    @test length(chosen(editor)) == 2
    return nothing
end

function shouldTurnTheSelectionAroundItsMiddle()
    #given
    editor = editor_with_two_chosen()

    #when
    turn!(editor, 2)

    #then
    angle = -2TURN_STEP
    turned(p) = Point(300, 250) + Wonderwerk.rotated(p - Point(300, 250), angle)
    @test shelf_of(editor).part.angle ≈ angle
    @test middle(ball_of(editor).part).x ≈ turned(Point(100, 300)).x atol = 1
    @test middle(ball_of(editor).part).y ≈ turned(Point(100, 300)).y atol = 1
    @test middle(shelf_of(editor).part).x ≈ turned(Point(500, 200)).x atol = 1
    return nothing
end

function shouldResizeTheSelectionTogether()
    #given
    editor = editor_with_two_chosen()

    #when
    Wonderwerk.resize!(editor, 1)

    #then
    @test shelf_of(editor).part.length == 180
    @test ball_of(editor).part.radius == 20
    @test middle(ball_of(editor).part).x ≈ 300 - 200 * 180 / 160 atol = 1
    @test middle(shelf_of(editor).part).x ≈ 300 + 200 * 180 / 160 atol = 1
    return nothing
end

# A line hung between two poles, as Oupa's telephone line is.
function shouldKeepALineOnItsPolesWhenTheyGrowTogether()
    for steps in (2, -2)
        #given
        editor = Editor(edited_file())
        poles = [Ramp(400, 230, pi / 2, 460, Wonderwerk.STEEL), Ramp(900, 230, pi / 2, 460, Wonderwerk.STEEL)]
        line = Wonderwerk.Prop(650, 350, 500, 110, "phone-line", false)
        Wonderwerk.add!.(Ref(editor), ["steel ramp", "steel ramp", "prop"], Ref(Point(0, 0)))
        foreach((edited, part) -> edited.part = part, editor.parts[(end - 2):end], [poles; line])
        Wonderwerk.select!(editor, editor.parts[end - 2])
        append!(editor.others, editor.parts[(end - 1):end])

        #when
        Wonderwerk.resize!(editor, steps)

        #then
        left, right, hung = (edited.part for edited in editor.parts[(end - 2):end])
        @test hung.width ≈ right.x - left.x atol = 1
        @test middle(hung).x ≈ (left.x + right.x) / 2 atol = 1
        @test hung.y + hung.height ≈ left.y + left.length / 2 atol = 1
    end
    return nothing
end

function shouldKeepABrickItsSizeWhileTheRestOfTheSelectionGrows()
    #given
    editor = Editor(edited_file())
    poles = [Ramp(400, 230, pi / 2, 460, Wonderwerk.STEEL), Ramp(900, 230, pi / 2, 460, Wonderwerk.STEEL)]
    line = Wonderwerk.Prop(650, 350, 500, 110, "phone-line", false)
    brick = Brick(650, 26, 0, 40)
    Wonderwerk.add!.(Ref(editor), ["steel ramp", "steel ramp", "prop", "brick"], Ref(Point(0, 0)))
    foreach((edited, part) -> edited.part = part, editor.parts[(end - 3):end], [poles; line; brick])
    Wonderwerk.select!(editor, editor.parts[end])
    append!(editor.others, editor.parts[(end - 3):(end - 1)])

    #when
    Wonderwerk.resize!(editor, 2)

    #then
    left, right, hung, kept = (edited.part for edited in editor.parts[(end - 3):end])
    @test left.length > 460
    @test hung.width ≈ right.x - left.x atol = 1
    @test hung.y + hung.height ≈ left.y + left.length / 2 atol = 1
    @test kept.length == 40
    @test kept.y < 26
    return nothing
end

function shouldTurnTheSelectionInSmallStepsAndABrickToTheNearestAngleItCanHave()
    #given
    editor = Editor(edited_file())
    Wonderwerk.add!.(Ref(editor), ["ramp", "brick"], Ref(Point(0, 0)))
    foreach((edited, part) -> edited.part = part, editor.parts[(end - 1):end], [Ramp(300, 200, 0, 200), Brick(500, 200, 0)])
    Wonderwerk.select!(editor, editor.parts[end])
    push!(editor.others, editor.parts[end - 1])
    plank, brick = editor.parts[end - 1], editor.parts[end]

    #when
    turn!(editor, 1)

    #then
    @test plank.part.angle ≈ -TURN_STEP
    @test brick.part.angle ≈ 0

    #when
    turn!(editor, 5)

    #then
    @test plank.part.angle ≈ -6TURN_STEP
    @test brick.part.angle ≈ -Wonderwerk.BRICK_TURN
    return nothing
end

function shouldRemoveTheWholeSelection()
    #given
    editor = editor_with_two_chosen()

    #when
    Wonderwerk.remove!(editor)

    #then
    @test !any(edited -> edited.part isa Wonderwerk.Ball || edited.name == "shelf", editor.parts)
    @test isempty(chosen(editor))
    return nothing
end

function shouldOfferEveryKindOfPartThatAPuzzleFileCanHold()
    #given
    source = read(joinpath(pkgdir(Wonderwerk), "src", "puzzles", "files.jl"), String)

    #when
    kinds = Set(m.captures[1] for m in eachmatch(r"kind == \"([a-z ]+)\"", source))

    #then
    @test !isempty(kinds)
    @test issubset(kinds, Set(Wonderwerk.ADDED_KINDS))
    return nothing
end

function selecting_tests()
    @testset "selecting" begin
        shouldAddAPartToTheSelectionWithCtrl()
        shouldUnselectOnlyThatPartWithCtrl()
        shouldSelectOnlyAnotherPartClickedWithoutCtrl()
        shouldSelectNothingWhenEmptySpaceIsClicked()
        shouldSelectEverythingTheBoxTouches()
        shouldMoveTheSelectionTogether()
        shouldTurnTheSelectionAroundItsMiddle()
        shouldResizeTheSelectionTogether()
        shouldKeepALineOnItsPolesWhenTheyGrowTogether()
        shouldKeepABrickItsSizeWhileTheRestOfTheSelectionGrows()
        shouldTurnTheSelectionInSmallStepsAndABrickToTheNearestAngleItCanHave()
        shouldRemoveTheWholeSelection()
        shouldOfferEveryKindOfPartThatAPuzzleFileCanHold()
    end
    foreach(file -> rm(Wonderwerk.unsaved_copy(file); force=true), EDITED_FILES)
    return nothing
end
