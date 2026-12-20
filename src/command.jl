const USAGE = """
    wonderwerk                         play
    wonderwerk --self-test [PICTURE]   play by itself, report, and save a picture if asked"""

function (@main)(args)
    if isempty(args)
        return play_game() ? 0 : 1
    elseif length(args) <= 2 && args[1] == "--self-test"
        return self_test(length(args) == 2 ? args[2] : "") ? 0 : 1
    end
    println(Core.stdout, USAGE)
    return 2
end
