const USAGE = """
    wonderwerk                         play
    wonderwerk --self-test [PICTURE]   play by itself, report, and save a picture if asked"""

# The launcher of the packaged game looks for this code.
const NO_WINDOW = 3

function (@main)(args)
    if isempty(args)
        return play_game() ? 0 : NO_WINDOW
    elseif length(args) <= 2 && args[1] == "--self-test"
        works = self_test(length(args) == 2 ? args[2] : "")
        return works ? 0 : Raylib.had_window() ? 1 : NO_WINDOW
    end
    println(Core.stdout, USAGE)
    return 2
end
