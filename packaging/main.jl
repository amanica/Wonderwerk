using Wonderwerk: Wonderwerk

# Read while compiling, for a computer that starts the program without a launch script.
const BUILT_VERSION = get(ENV, "WONDERWERK_VERSION", "")

function (@main)(args)
    ENV["WONDERWERK_PACKAGED"] = "yes"
    if isempty(get(ENV, "WONDERWERK_VERSION", ""))
        ENV["WONDERWERK_VERSION"] = BUILT_VERSION
    end
    return Wonderwerk.main(args)
end
