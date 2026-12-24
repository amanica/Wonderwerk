using Wonderwerk: Editor, EditedPart, FIXED, MOVABLE, IN_INVENTORY, edited_parts, with_parts, save!, middle

const EDITED_TEXT = """
# A puzzle to edit.
title = "Edited"
goal = "Get the ball in."
draft = true

[bonus]
goal = "Touch the crown."
crown = [400, 300]

[[hint]]
text = "Look."

[[fixed]]
kind = "floor"
height = 6

# The ball that falls.
[[fixed]]
kind = "ball"
at = [100, 300]
radius = 18

[[fixed]]
kind = "basket"
at = [100, 12]
width = 110
height = 70

[[movable]]
name = "shelf"
kind = "ramp"
at = [500, 200]
length = 160

# Too short.
[[inventory]]
name = "steel ramp"
kind = "ramp"
length = 80
material = "steel"

[[solution]]
title = "Nothing to do"
steps = [
    { move = "shelf", to = [520, 200] },
]
"""

is_same(a, b) = a == b || a isa AbstractFloat && a ≈ b
function is_same(a::Part, b::Part)
    typeof(a) == typeof(b) || return false
    return all(name -> is_same(getfield(a, name), getfield(b, name)), fieldnames(typeof(a)))
end
is_same(a::EditedPart, b::EditedPart) =
    is_same(a.part, b.part) && (a.role, a.name, a.comment) == (b.role, b.name, b.comment)

# Their unsaved copies are removed after the tests, so that none is left in the temporary folder.
const EDITED_FILES = String[]

function edited_file(text=EDITED_TEXT)
    file = joinpath(mktempdir(), "01-edited.toml")
    write(file, text)
    push!(EDITED_FILES, file)
    return file
end

function shouldReadEachPartWithItsRoleNameAndComment()
    #given
    text = EDITED_TEXT

    #when
    parts = edited_parts(text)

    #then
    @test [p.role for p in parts] == [FIXED, FIXED, FIXED, MOVABLE, IN_INVENTORY]
    @test parts[2].part isa Ball && parts[2].comment == "# The ball that falls."
    @test parts[4].name == "shelf" && parts[4].part isa Ramp
    @test parts[5].name == "steel ramp" && parts[5].comment == "# Too short."
end

function shouldWriteThePartsSoThatTheyReadTheSame()
    #given
    text = EDITED_TEXT

    #when
    written = with_parts(text, edited_parts(text))

    #then
    @test all(map(is_same, edited_parts(written), edited_parts(text)))
    @test occursin("# The ball that falls.\n[[fixed]]", written)
end

function shouldKeepEverythingButTheParts()
    #given
    text = EDITED_TEXT

    #when
    written = with_parts(text, EditedPart[])

    #then
    @test !occursin("[[fixed]]", written) && !occursin("# Too short.", written)
    @test startswith(written, "# A puzzle to edit.\ntitle = \"Edited\"")
    @test occursin("[[hint]]\ntext = \"Look.\"", written)
    @test occursin("{ move = \"shelf\", to = [520, 200] },", written)
    @test read_puzzle(written).bonus.crown == Point(400, 300)
end

function shouldMoveAFixedPart()
    #given
    editor = Editor(edited_file())

    #when
    grab!(editor, Point(100, 300))
    drag!(editor, Point(150, 320))
    release!(editor)

    #then
    @test middle(editor.parts[2].part) == Point(150, 320)
    @test editor.selected === editor.parts[2]
end

function shouldMoveToWholePixels()
    #given
    editor = Editor(edited_file())

    #when
    grab!(editor, Point(100, 300))
    drag!(editor, Point(150.4, 320.7))
    release!(editor)

    #then
    @test middle(editor.parts[2].part) == Point(150, 321)
end

function shouldKeepTheFloorWhereItIs()
    #given
    editor = Editor(edited_file())

    #when
    grab!(editor, Point(600, 3))
    drag!(editor, Point(600, 200))
    release!(editor)
    Wonderwerk.take_new!(editor, "floor", Point(300, 400))
    Wonderwerk.drop!(editor, Point(300, 400), true)

    #then
    @test [edited.part.height for edited in editor.parts if edited.part isa Floor] == [6]
end

function shouldSelectTheFloorThereIsInsteadOfAddingAnother()
    #given
    editor = Editor(edited_file())

    #when
    Wonderwerk.take_new!(editor, "floor", Point(300, 400))
    Wonderwerk.drop!(editor, Point(1000, 400), false)

    #then
    @test count(edited -> edited.part isa Floor, editor.parts) == 1 && editor.selected.part isa Floor
end

function shouldMoveTheCrown()
    #given
    editor = Editor(edited_file())

    #when
    grab!(editor, Point(402, 300))
    drag!(editor, Point(452, 300))
    release!(editor)
    save!(editor)

    #then
    @test read_puzzle(read(editor.file, String)).bonus.crown == Point(450, 300)
end

function shouldAddAPartWhereItIsAsked()
    #given
    editor = Editor(edited_file())

    #when
    Wonderwerk.add!(editor, "seesaw", Point(300, 250))

    #then
    added = last(editor.parts)
    @test added.part isa Seesaw && middle(added.part) == Point(300, 250)
    @test added.role == FIXED && editor.selected === added
end

function shouldGiveAPartANameWhenItBecomesMovable()
    #given
    editor = Editor(edited_file())
    Wonderwerk.add!(editor, "ramp", Point(300, 250))

    #when
    Wonderwerk.change_role!(editor)

    #then
    added = last(editor.parts)
    @test added.role == MOVABLE && added.name == "ramp"
    Wonderwerk.change_role!(editor)
    @test added.role == FIXED
end

# Where to press on the inventory window: on a part, or on its count's buttons.
on_slot(editor, k) = middle_of(Wonderwerk.slot_area(editor, k)) - Point(40, 0)
on_plus(editor, k) = middle_of(Wonderwerk.plus_area(editor, k))
on_minus(editor, k) = middle_of(Wonderwerk.minus_area(editor, k))

function drop_new!(editor, kind, at)
    Wonderwerk.take_new!(editor, kind, Point(0, 0))
    Wonderwerk.drop!(editor, at, false)
    return nothing
end

inventory_counts(editor) = [(first(group).name, length(group)) for group in Wonderwerk.groups(editor)]

function shouldPutADroppedPartInTheInventory()
    #given
    editor = Editor(edited_file())

    #when
    drop_new!(editor, "seesaw", on_slot(editor, 1))
    drop_new!(editor, "seesaw", on_slot(editor, 1))

    #then
    @test inventory_counts(editor) == [("steel ramp", 1), ("seesaw", 2)]
end

function shouldTakeOneOutOfTheInventory()
    #given
    editor = Editor(edited_file())
    Wonderwerk.press!(editor, on_plus(editor, 1), Point(0, 0))

    #when
    Wonderwerk.press!(editor, on_slot(editor, 1), Point(300, 200))
    Wonderwerk.drag!(editor, Point(-200, -200), Point(320, 210))
    Wonderwerk.drop!(editor, Point(-200, -200), true)

    #then
    @test inventory_counts(editor) == [("steel ramp", 1)]
    taken = last(editor.parts)
    @test taken.role == MOVABLE && taken.name == "steel ramp" && middle(taken.part) == Point(320, 210)
end

function shouldSetHowManyThereAre()
    #given
    editor = Editor(edited_file())

    #when
    Wonderwerk.press!(editor, on_plus(editor, 1), Point(0, 0))
    Wonderwerk.press!(editor, on_plus(editor, 1), Point(0, 0))
    Wonderwerk.press!(editor, on_minus(editor, 1), Point(0, 0))

    #then
    @test inventory_counts(editor) == [("steel ramp", 2)]
    Wonderwerk.press!(editor, on_minus(editor, 1), Point(0, 0))
    Wonderwerk.press!(editor, on_minus(editor, 1), Point(0, 0))
    @test isempty(Wonderwerk.groups(editor))
end

function shouldResizeEveryCopyInTheInventory()
    #given
    editor = Editor(edited_file())
    Wonderwerk.press!(editor, on_plus(editor, 1), Point(0, 0))
    Wonderwerk.press!(editor, on_slot(editor, 1), Point(0, 0))
    Wonderwerk.drop!(editor, on_slot(editor, 1), false)

    #when
    Wonderwerk.resize!(editor, 1)

    #then
    @test [edited.part.length for edited in only(Wonderwerk.groups(editor))] == [100, 100]
end

function shouldRemoveAPartDroppedOnThePanel()
    #given
    editor = Editor(edited_file())
    Wonderwerk.take_new!(editor, "ball", Point(300, 300))

    #when
    Wonderwerk.drop!(editor, Point(-200, -200), false)

    #then
    @test length(editor.parts) == 5 && editor.held === nothing
end

function shouldFoldTheInventoryAway()
    #given
    editor = Editor(edited_file())
    on_part = on_slot(editor, 1)

    #when
    Wonderwerk.press!(editor, middle_of(Wonderwerk.fold_area(editor)), Point(0, 0))

    #then
    @test !editor.is_shelf_open
    Wonderwerk.take_new!(editor, "ball", Point(300, 300))
    Wonderwerk.drop!(editor, on_part, true)
    @test last(editor.parts).role == FIXED
end

function shouldMoveTheInventoryByItsTitle()
    #given
    editor = Editor(edited_file())
    title = Point(editor.shelf.x + 40, editor.shelf.y + 10)

    #when
    Wonderwerk.press!(editor, title, Point(0, 0))
    Wonderwerk.drag!(editor, title + Point(100, 50), Point(0, 0))
    Wonderwerk.drop!(editor, title + Point(100, 50), true)

    #then
    @test editor.shelf == Point(112, 62)
end

function shouldWriteTheInventoryWithoutPlaces()
    #given
    editor = Editor(edited_file())

    #when
    save!(editor)

    #then
    text = read(editor.file, String)
    @test occursin("[[inventory]]\nname = \"steel ramp\"\nkind = \"ramp\"\nlength = 80", text)
end

function shouldKeepABasketFixed()
    #given
    editor = Editor(edited_file())
    grab!(editor, Point(100, 14))
    release!(editor)

    #when
    Wonderwerk.change_role!(editor)

    #then
    @test editor.selected.part isa Basket && editor.selected.role == FIXED
end

function shouldTurnAndResizeTheSelectedPart()
    #given
    editor = Editor(edited_file())
    grab!(editor, Point(500, 200))
    release!(editor)

    #when
    turn!(editor, 2)
    Wonderwerk.resize!(editor, 1)

    #then
    shelf = editor.selected.part
    @test shelf.angle ≈ -deg2rad(15)
    @test shelf.length == 180
end

function shouldRemoveTheSelectedPart()
    #given
    editor = Editor(edited_file())
    grab!(editor, Point(500, 200))
    release!(editor)

    #when
    Wonderwerk.remove!(editor)

    #then
    @test length(editor.parts) == 4 && editor.selected === nothing
    save!(editor)
    @test isempty(read_puzzle(read(editor.file, String)).movable)
end

# An adventure of one draft puzzle in its own folder, as the game reads it from a checkout.
function editing_game(text=EDITED_TEXT)
    folder = joinpath(mktempdir(), "edited")
    mkpath(folder)
    write(joinpath(folder, "adventure.toml"), "title = \"Edited\"\n")
    write(joinpath(folder, "01-edited.toml"), text)
    push!(EDITED_FILES, joinpath(folder, "01-edited.toml"))
    game = Game(Wonderwerk.read_adventure(folder); puzzle_folder=folder)
    Wonderwerk.open_puzzle!(game, 1)
    return game, folder
end

function shouldEditOnlyADraft()
    #given
    game, _ = editing_game(replace(EDITED_TEXT, "draft = true\n" => ""))

    #when
    Wonderwerk.toggle_editing!(game)

    #then
    @test game.editor === nothing
end

function shouldPlayWhatWasEditedWithoutSavingIt()
    #given
    game, folder = editing_game()
    Wonderwerk.toggle_editing!(game)
    editor = game.editor
    grab!(editor, Point(500, 200))
    drag!(editor, Point(560, 240))
    release!(editor)

    #when
    Wonderwerk.toggle_editing!(game)

    #then
    @test game.editor === nothing
    @test middle(only(game.workbench.placed).part) == Point(560, 240)
    @test !occursin("at = [560, 240]", read(joinpath(folder, "01-edited.toml"), String))
end

function shouldComeBackToTheEditsThatWereNotSaved()
    #given
    game, folder = editing_game()
    Wonderwerk.toggle_editing!(game)
    grab!(game.editor, Point(500, 200))
    drag!(game.editor, Point(560, 240))
    release!(game.editor)
    Wonderwerk.toggle_editing!(game)
    Wonderwerk.choose_puzzle!(game)
    Wonderwerk.open_puzzle!(game, 1)

    #when
    Wonderwerk.toggle_editing!(game)

    #then
    @test middle(only(edited.part for edited in game.editor.parts if edited.name == "shelf")) == Point(560, 240)
end

function shouldSaveTheEditsOnlyWhenAsked()
    #given
    game, folder = editing_game()
    Wonderwerk.toggle_editing!(game)
    grab!(game.editor, Point(500, 200))
    drag!(game.editor, Point(560, 240))
    release!(game.editor)
    Wonderwerk.toggle_editing!(game)
    Wonderwerk.toggle_editing!(game)

    #when
    save!(game.editor)

    #then
    @test occursin("at = [560, 240]", read(joinpath(folder, "01-edited.toml"), String))
    @test !isfile(Wonderwerk.unsaved_copy(joinpath(folder, "01-edited.toml")))
end

function shouldResetEditsThatWerePlayed()
    #given
    game, folder = editing_game()
    Wonderwerk.toggle_editing!(game)
    grab!(game.editor, Point(500, 200))
    drag!(game.editor, Point(560, 240))
    release!(game.editor)
    Wonderwerk.toggle_editing!(game)
    Wonderwerk.toggle_editing!(game)

    #when
    Wonderwerk.reset_edits!(game.editor)

    #then
    @test middle(only(edited.part for edited in game.editor.parts if edited.name == "shelf")) == Point(500, 200)
    @test !isfile(Wonderwerk.unsaved_copy(joinpath(folder, "01-edited.toml")))
end

function shouldResetToWhatWasSaved()
    #given
    editor = Editor(edited_file())
    grab!(editor, Point(500, 200))
    drag!(editor, Point(560, 240))
    release!(editor)
    Wonderwerk.take_new!(editor, "ball", Point(300, 300))
    Wonderwerk.drop!(editor, Point(300, 300), true)

    #when
    Wonderwerk.reset_edits!(editor)

    #then
    @test length(editor.parts) == length(Editor(editor.file).parts)
    @test middle(only(edited.part for edited in editor.parts if edited.name == "shelf")) == Point(500, 200)
end

function shouldTurnResizeAndRemoveWithTheButtonsBesideAPart()
    #given
    game, _ = editing_game()
    Wonderwerk.toggle_editing!(game)
    editor = game.editor
    shelf = only(edited for edited in editor.parts if edited.name == "shelf")
    grab!(editor, Point(500, 200))
    release!(editor)
    spot(action) = only(s for s in Wonderwerk.edit_spots(editor, game.workbench.view) if s.action == action).at
    angle, length = shelf.part.angle, shelf.part.length

    #when
    Wonderwerk.click_editor!(game, spot(Wonderwerk.EDIT_CLOCKWISE))
    Wonderwerk.click_editor!(game, spot(Wonderwerk.EDIT_LARGER))
    changed = (shelf.part.angle, shelf.part.length)
    Wonderwerk.click_editor!(game, spot(Wonderwerk.EDIT_REMOVE))

    #then
    @test changed == (angle - Wonderwerk.TURN_STEP, length + 20)
    @test shelf ∉ editor.parts
end

function shouldNotOfferToTurnABall()
    #given
    game, _ = editing_game()
    Wonderwerk.toggle_editing!(game)
    editor = game.editor

    #when
    grab!(editor, Point(100, 300))
    release!(editor)

    #then
    @test [s.action for s in Wonderwerk.edit_spots(editor, game.workbench.view)] ==
          [Wonderwerk.EDIT_SMALLER, Wonderwerk.EDIT_LARGER, Wonderwerk.EDIT_REMOVE]
end

function shouldZoomWhileEditing()
    #given
    game, _ = editing_game(replace(EDITED_TEXT, "draft = true\n" => "draft = true\ncontrols = []\n"))
    Wonderwerk.toggle_editing!(game)
    view = game.workbench.view
    before = view.zoom

    #when
    Wonderwerk.click_editor!(game, middle_of(Wonderwerk.zoom_button(view, Wonderwerk.ZOOM_IN)))

    #then
    @test view.zoom > before
end

function shouldFitEveryPictureInItsBox()
    #given
    editor = Editor(edited_file())
    box = Wonderwerk.Area(10, 20, 90, 42)

    #when
    corners = map(Wonderwerk.ADDED_KINDS) do kind
        part = Wonderwerk.new_part(editor, kind, Point(0, 0))
        view = Wonderwerk.picture_view(part, box)
        lo, hi = Wonderwerk.picture_bounds(part)
        return [Point(box.x, box.y) + view.zoom * Wonderwerk.to_canvas(view, p) for p in (lo, hi)]
    end

    #then
    @test all(p -> box.x + 4 <= p.x <= box.x + box.width - 4 && box.y + 4 <= p.y <= box.y + box.height - 4, reduce(vcat, corners))
end

function shouldShowWhereTheInventoryEditorCanBeDragged()
    #given
    editor = Editor(edited_file())

    #when
    on_title = Wonderwerk.is_on_shelf_title(editor, Point(editor.shelf.x + 40, editor.shelf.y + 10))
    on_fold = Wonderwerk.is_on_shelf_title(editor, middle_of(Wonderwerk.fold_area(editor)))

    #then
    @test on_title && !on_fold
end

function shouldPickAPropsPictureFromAllOfThem()
    #given
    editor = Editor(edited_file(), "oupas-workshop")
    view = Wonderwerk.View(Point(1100, 640), Wonderwerk.USUAL_WIDTH, Wonderwerk.USUAL_HEIGHT)
    Wonderwerk.take_new!(editor, "prop", Point(300, 300))
    Wonderwerk.drop!(editor, Point(300, 300), true)
    names = Wonderwerk.prop_names("oupas-workshop")
    actions = [s.action for s in Wonderwerk.edit_spots(editor, view)]

    #when
    Wonderwerk.use!(editor, Wonderwerk.EDIT_PICTURE)
    was_picking = editor.is_picking
    Wonderwerk.press_picker!(editor, view, middle_of(Wonderwerk.picture_cell(view, editor, 3)))

    #then
    @test actions == [
        Wonderwerk.EDIT_PICTURE, Wonderwerk.EDIT_ANTICLOCKWISE, Wonderwerk.EDIT_SMALLER,
        Wonderwerk.EDIT_LARGER, Wonderwerk.EDIT_CLOCKWISE, Wonderwerk.EDIT_REMOVE,
    ]
    @test was_picking && !editor.is_picking
    @test last(split(editor.selected.part.picture, '/')) == names[3]
end

function shouldCloseThePickerWithItsButton()
    #given
    editor = Editor(edited_file(), "oupas-workshop")
    view = Wonderwerk.View(Point(1100, 640), Wonderwerk.USUAL_WIDTH, Wonderwerk.USUAL_HEIGHT)
    Wonderwerk.take_new!(editor, "prop", Point(300, 300))
    Wonderwerk.drop!(editor, Point(300, 300), true)
    picture = editor.selected.part.picture
    Wonderwerk.use!(editor, Wonderwerk.EDIT_PICTURE)
    close = middle_of(Wonderwerk.picker_close(editor, view))

    #when
    tip = Wonderwerk.picker_tip(editor, view, close)
    Wonderwerk.press_picker!(editor, view, close)

    #then
    @test tip == "Close (ESC)"
    @test !editor.is_picking && editor.selected.part.picture == picture
end

function shouldSayTheWheelScrollsOnTheScrollBar()
    #given
    editor = Editor(edited_file(), "oupas-workshop")
    tall = Wonderwerk.View(Point(1100, 640), Wonderwerk.USUAL_WIDTH, Wonderwerk.USUAL_HEIGHT)
    short = Wonderwerk.View(Point(1100, 640), Wonderwerk.USUAL_WIDTH, 300)
    Wonderwerk.take_new!(editor, "prop", Point(300, 200))
    Wonderwerk.drop!(editor, Point(300, 200), true)
    Wonderwerk.use!(editor, Wonderwerk.EDIT_PICTURE)
    bar = Wonderwerk.picker_scroll_bar(editor, short)

    #when
    tip = Wonderwerk.picker_tip(editor, short, middle_of(bar))
    Wonderwerk.press_picker!(editor, short, middle_of(bar))

    #then
    @test Wonderwerk.picker_scroll_bar(editor, tall) === nothing
    @test tip == "The mouse wheel scrolls"
    @test editor.is_picking
end

function shouldCloseThePickerOutsideIt()
    #given
    editor = Editor(edited_file(), "oupas-workshop")
    view = Wonderwerk.View(Point(1100, 640), Wonderwerk.USUAL_WIDTH, Wonderwerk.USUAL_HEIGHT)
    Wonderwerk.take_new!(editor, "prop", Point(300, 300))
    Wonderwerk.drop!(editor, Point(300, 300), true)
    picture = editor.selected.part.picture
    Wonderwerk.use!(editor, Wonderwerk.EDIT_PICTURE)

    #when
    Wonderwerk.press_picker!(editor, view, Point(2, 2))

    #then
    @test !editor.is_picking && editor.selected.part.picture == picture
end

function shouldTurnAndResizeFurtherByDraggingAButton()
    #given
    game, _ = editing_game()
    Wonderwerk.toggle_editing!(game)
    editor, view = game.editor, game.workbench.view
    shelf = only(edited for edited in editor.parts if edited.name == "shelf")
    grab!(editor, Point(500, 200))
    release!(editor)
    angle, length = shelf.part.angle, shelf.part.length
    spot(action) = only(s for s in Wonderwerk.edit_spots(editor, view) if s.action == action).at
    turn = spot(Wonderwerk.EDIT_CLOCKWISE)

    #when
    Wonderwerk.click_editor!(game, turn)
    Wonderwerk.drag!(editor, turn + Point(32, 32), Point(0, 0))
    Wonderwerk.drop!(editor, turn + Point(32, 32), true)
    larger = spot(Wonderwerk.EDIT_LARGER)
    Wonderwerk.click_editor!(game, larger)
    Wonderwerk.drag!(editor, larger + Point(0, -16), Point(0, 0))
    Wonderwerk.drag!(editor, larger + Point(-16, 16), Point(0, 0))
    Wonderwerk.drop!(editor, larger, true)

    #then
    @test shelf.part.angle ≈ angle - 3Wonderwerk.TURN_STEP
    @test shelf.part.length == length - 20
end

function shouldTurnAPropAndKeepItsAngle()
    #given
    editor = Editor(edited_file(), "oupas-workshop")
    Wonderwerk.take_new!(editor, "prop", Point(300, 300))
    Wonderwerk.drop!(editor, Point(300, 300), true)

    #when
    Wonderwerk.turn!(editor, 2)
    save!(editor)

    #then
    prop = only(edited.part for edited in Editor(editor.file).parts if edited.part isa Wonderwerk.Prop)
    @test prop.angle ≈ -2Wonderwerk.TURN_STEP
end

function shouldStretchAPropOneWayOrBoth()
    #given
    game, _ = editing_game()
    Wonderwerk.toggle_editing!(game)
    editor, view = game.editor, game.workbench.view
    Wonderwerk.take_new!(editor, "prop", Point(300, 300))
    Wonderwerk.drop!(editor, Point(300, 300), true)
    prop = editor.selected
    handle(kind) = only(h for h in Wonderwerk.size_handles(editor, view) if h.kind == kind).at
    function stretch(from, by)
        Wonderwerk.click_editor!(game, from)
        Wonderwerk.drag!(editor, from + by, Wonderwerk.to_world(view, from + by))
        Wonderwerk.drop!(editor, from + by, true)
        return nothing
    end
    zoom = view.zoom

    #when
    stretch(handle(Wonderwerk.WIDTH_HANDLE), Point(20, 0))
    wide = (prop.part.width, prop.part.height)
    stretch(handle(Wonderwerk.HEIGHT_HANDLE), Point(0, -10))
    tall = (prop.part.width, prop.part.height)
    stretch(handle(Wonderwerk.CORNER_HANDLE), Point(-10, 10))

    #then
    @test wide[1] ≈ 100 + 40 / zoom atol = 1
    @test wide[2] == 100
    @test tall[1] == wide[1]
    @test tall[2] ≈ 100 + 20 / zoom atol = 1
    @test prop.part.width ≈ wide[1] - 20 / zoom atol = 1
    @test prop.part.height ≈ tall[2] - 20 / zoom atol = 1
end

function editor_tests()
    @testset "editor" begin
        shouldReadEachPartWithItsRoleNameAndComment()
        shouldWriteThePartsSoThatTheyReadTheSame()
        shouldKeepEverythingButTheParts()
        shouldMoveAFixedPart()
        shouldMoveToWholePixels()
        shouldKeepTheFloorWhereItIs()
        shouldSelectTheFloorThereIsInsteadOfAddingAnother()
        shouldMoveTheCrown()
        shouldAddAPartWhereItIsAsked()
        shouldGiveAPartANameWhenItBecomesMovable()
        shouldKeepABasketFixed()
        shouldPutADroppedPartInTheInventory()
        shouldTakeOneOutOfTheInventory()
        shouldSetHowManyThereAre()
        shouldResizeEveryCopyInTheInventory()
        shouldRemoveAPartDroppedOnThePanel()
        shouldFoldTheInventoryAway()
        shouldMoveTheInventoryByItsTitle()
        shouldWriteTheInventoryWithoutPlaces()
        shouldTurnAndResizeTheSelectedPart()
        shouldRemoveTheSelectedPart()
        shouldEditOnlyADraft()
        shouldPlayWhatWasEditedWithoutSavingIt()
        shouldComeBackToTheEditsThatWereNotSaved()
        shouldSaveTheEditsOnlyWhenAsked()
        shouldResetEditsThatWerePlayed()
        shouldTurnAndResizeFurtherByDraggingAButton()
        shouldTurnAPropAndKeepItsAngle()
        shouldStretchAPropOneWayOrBoth()
        shouldResetToWhatWasSaved()
        shouldTurnResizeAndRemoveWithTheButtonsBesideAPart()
        shouldNotOfferToTurnABall()
        shouldZoomWhileEditing()
        shouldFitEveryPictureInItsBox()
        shouldShowWhereTheInventoryEditorCanBeDragged()
        shouldPickAPropsPictureFromAllOfThem()
        shouldCloseThePickerOutsideIt()
        shouldCloseThePickerWithItsButton()
        shouldSayTheWheelScrollsOnTheScrollBar()
    end
    foreach(file -> rm(Wonderwerk.unsaved_copy(file); force=true), EDITED_FILES)
    return nothing
end
