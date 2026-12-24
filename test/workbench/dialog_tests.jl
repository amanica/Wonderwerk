using Wonderwerk: Dialog, dialog_area, dialog_title, dialog_close, dialog_row, dialog_scroll_bar, row_at, scroll_dialog!,
    grab_dialog!, drag_dialog!, release_dialog!, is_dialog_lit, dialog_tip, Area

const BOARD = Area(0, 0, 900, 600)

two_column_dialog() = Dialog("Pick", 300, 50, 100, 2, 3)

function shouldPutADialogInTheMiddleOfTheBoard()
    #given
    dialog = two_column_dialog()

    #when
    area = dialog_area(dialog, BOARD)

    #then
    @test (area.x + area.width / 2, area.y + area.height / 2) == (450, 300)
    @test area.height == 50 + 3 * 100 + 12
    return nothing
end

function shouldFindTheRowUnderTheMouseInColumns()
    #given
    dialog = two_column_dialog()

    #when
    found = row_at(dialog, BOARD, 6, middle_of(dialog_row(dialog, BOARD, 4)))

    #then
    @test found == 4
    @test row_at(dialog, BOARD, 3, middle_of(dialog_row(dialog, BOARD, 4))) === nothing
    return nothing
end

function shouldScrollByWholeRowsOnlyWhenTheyDoNotAllFit()
    #given
    dialog = two_column_dialog()

    #when
    scroll_dialog!(dialog, BOARD, 10, 5)

    #then
    @test dialog_scroll_bar(dialog, BOARD, 6) === nothing
    @test dialog_scroll_bar(dialog, BOARD, 10) !== nothing
    @test row_at(dialog, BOARD, 10, middle_of(dialog_row(dialog, BOARD, 9))) == 9
    @test dialog.scroll == 2 * 100
    return nothing
end

function shouldMoveADialogByItsTitleAndLightIt()
    #given
    dialog = two_column_dialog()
    area = dialog_area(dialog, BOARD)
    title = middle_of(dialog_title(dialog, BOARD))
    lit_over_title = is_dialog_lit(dialog, BOARD, title)
    lit_over_close = is_dialog_lit(dialog, BOARD, middle_of(dialog_close(dialog, BOARD)))

    #when
    grab_dialog!(dialog, title)
    drag_dialog!(dialog, BOARD, title + Point(30, -40))
    lit_while_held = is_dialog_lit(dialog, BOARD, Point(-100, -100))
    release_dialog!(dialog)

    #then
    moved = dialog_area(dialog, BOARD)
    @test (moved.x, moved.y) == (area.x + 30, area.y - 40)
    @test lit_over_title && lit_while_held && !lit_over_close
    @test !is_dialog_lit(dialog, BOARD, Point(-100, -100))
    return nothing
end

function shouldKeepADialogOnTheBoard()
    #given
    dialog = two_column_dialog()
    title = middle_of(dialog_title(dialog, BOARD))
    grab_dialog!(dialog, title)

    #when
    drag_dialog!(dialog, BOARD, title + Point(5000, 5000))
    drag_dialog!(dialog, BOARD, title + Point(4990, 4990))

    #then
    area = dialog_area(dialog, BOARD)
    @test (area.x + area.width, area.y + area.height) == (900 - 10, 600 - 10)
    return nothing
end

function shouldTellWhatTheDialogsButtonsDo()
    #given
    dialog = two_column_dialog()

    #when
    close = dialog_tip(dialog, BOARD, 10, middle_of(dialog_close(dialog, BOARD)))
    bar = dialog_tip(dialog, BOARD, 10, middle_of(something(dialog_scroll_bar(dialog, BOARD, 10))))
    title = dialog_tip(dialog, BOARD, 10, middle_of(dialog_title(dialog, BOARD)))

    #then
    @test (close, bar, title) == ("Close (ESC)", "The mouse wheel scrolls", "Drag to move it")
    return nothing
end

dialog_tests = [
    shouldPutADialogInTheMiddleOfTheBoard,
    shouldFindTheRowUnderTheMouseInColumns,
    shouldScrollByWholeRowsOnlyWhenTheyDoNotAllFit,
    shouldMoveADialogByItsTitleAndLightIt,
    shouldKeepADialogOnTheBoard,
    shouldTellWhatTheDialogsButtonsDo,
]
