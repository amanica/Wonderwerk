using Wonderwerk: remember!, undo!, redo!, can_undo, can_redo

# As the game does once the mouse is let go.
function moved_ball!(editor, to)
    grab!(editor, middle(editor.parts[2].part))
    drag!(editor, to)
    release!(editor)
    remember!(editor)
    return nothing
end

function shouldUndoAMove()
    #given
    editor = Editor(edited_file())
    moved_ball!(editor, Point(150, 320))

    #when
    undo!(editor)

    #then
    @test middle(editor.parts[2].part) == Point(100, 300)
    @test !can_undo(editor)
    return nothing
end

function shouldRedoWhatWasUndone()
    #given
    editor = Editor(edited_file())
    moved_ball!(editor, Point(150, 320))
    moved_ball!(editor, Point(200, 320))
    undo!(editor)
    undo!(editor)

    #when
    redo!(editor)
    redo!(editor)

    #then
    @test middle(editor.parts[2].part) == Point(200, 320)
    @test !can_redo(editor)
    return nothing
end

function shouldTakeAWholeDragAsOneStep()
    #given
    editor = Editor(edited_file())
    grab!(editor, Point(100, 300))
    foreach(x -> drag!(editor, Point(x, 300)), 110:10:200)
    release!(editor)
    remember!(editor)

    #when
    undo!(editor)

    #then
    @test middle(editor.parts[2].part) == Point(100, 300)
    return nothing
end

function shouldForgetWhatCanBeRedoneAfterANewChange()
    #given
    editor = Editor(edited_file())
    moved_ball!(editor, Point(150, 320))
    undo!(editor)

    #when
    moved_ball!(editor, Point(100, 400))

    #then
    @test !can_redo(editor)
    redo!(editor)
    @test middle(editor.parts[2].part) == Point(100, 400)
    return nothing
end

function shouldBringBackWhatWasRemoved()
    #given
    editor = Editor(edited_file())
    count = length(editor.parts)
    grab!(editor, Point(100, 300))
    release!(editor)
    Wonderwerk.remove!(editor)
    remember!(editor)

    #when
    undo!(editor)

    #then
    @test length(editor.parts) == count
    @test editor.parts[2].part isa Wonderwerk.Ball
    return nothing
end

# Undoing again must not change what the history keeps.
function shouldKeepTheHistoryAsItWasWhenUndoneTwice()
    #given
    editor = Editor(edited_file())
    moved_ball!(editor, Point(150, 320))
    undo!(editor)
    moved = editor.parts[2]

    #when
    moved.part = Wonderwerk.moved(moved.part, Point(999, 999))
    redo!(editor)
    undo!(editor)

    #then
    @test middle(editor.parts[2].part) == Point(100, 300)
    return nothing
end

function shouldHaveUndoAndRedoButtons()
    #given
    workbench = Workbench(Puzzle("T", "G"; fixed=[Floor(6)]))
    left = Wonderwerk.panel(workbench.view).x - (Wonderwerk.USUAL_WIDTH - Wonderwerk.PANEL_WIDTH)
    on(area) = Point(left + area.x + area.width / 2, area.y + area.height / 2)

    #when
    areas = (Wonderwerk.UNDO_BUTTON, Wonderwerk.REDO_BUTTON, Wonderwerk.SAVE_BUTTON)
    found = [Wonderwerk.editor_button_at(workbench, on(area)) for area in areas]

    #then
    @test found == ["undo", "redo", "save"]
    # Beside the help button at the top, as while playing.
    @test all(area -> area.y == Wonderwerk.HELP_BUTTON.y && area.x < Wonderwerk.HELP_BUTTON.x, areas)
    @test Wonderwerk.editor_tip(workbench, on(Wonderwerk.UNDO_BUTTON)) == "Undo (Ctrl+Z)"
    return nothing
end

function editor_undo_tests()
    @testset "editor undo" begin
        shouldUndoAMove()
        shouldRedoWhatWasUndone()
        shouldTakeAWholeDragAsOneStep()
        shouldForgetWhatCanBeRedoneAfterANewChange()
        shouldBringBackWhatWasRemoved()
        shouldKeepTheHistoryAsItWasWhenUndoneTwice()
        shouldHaveUndoAndRedoButtons()
    end
    foreach(file -> rm(Wonderwerk.unsaved_copy(file); force=true), EDITED_FILES)
    return nothing
end
