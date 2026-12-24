using Wonderwerk: read_toml, text_at, number_at, whole_at, truth_at, list_at, point_at, words_at, table_at, has_key

const EVERY_KIND_OF_TOML = """
title = "Oupa's \\"best\\" marble" # after a value
world = [1460, 760]

# A comment on a line of its own.
[bonus]
goal = 'Up \\high'
crown = [ -12.5, 63 ]

[unlocks]
01-first-one = ["turning", "inventory"]

[[fixed]]
kind = "floor"
height = 20

[[fixed]]
kind = "ramp"
solid = true

[[solution]]
steps = [
    { move = "ramp", to = [224, 232.6] },
    {turn="ramp",clockwise=2},
]
"""

function shouldReadTheTomlThatPuzzleFilesUse()
    #given
    text = EVERY_KIND_OF_TOML

    #when
    d = read_toml(text)

    #then
    @test text_at(d, "title") == "Oupa's \"best\" marble"
    @test point_at(d, "world", Point(0, 0)) == Point(1460, 760)
    @test text_at(table_at(d, "bonus"), "goal") == "Up \\high"
    @test point_at(table_at(d, "bonus"), "crown", Point(0, 0)) == Point(-12.5, 63)
    @test words_at(table_at(d, "unlocks"), "01-first-one") == ["turning", "inventory"]
    fixed = list_at(d, "fixed")
    @test length(fixed) == 2
    @test number_at(fixed[1], "height") == 20
    @test truth_at(fixed[2], "solid", false)
    steps = list_at(only(list_at(d, "solution")), "steps")
    @test text_at(steps[1], "move") == "ramp"
    @test point_at(steps[1], "to", Point(0, 0)) == Point(224, 232.6)
    @test whole_at(steps[2], "clockwise", 0) == 2
    return nothing
end

function shouldGiveTheDefaultForWhatIsNotThere()
    #given
    d = read_toml("title = \"Bare\"\n")

    #when
    found = (has_key(d, "goal"), text_at(d, "goal", "none"), whole_at(d, "most_parts", 7), list_at(d, "fixed"))

    #then
    @test found == (false, "none", 7, [])
    return nothing
end

function shouldSayOnWhichLineTheTomlIsWrong()
    #given
    text = "title = \"One\"\n\ngoal = = \"Two\"\n"

    #when
    message = try
        read_toml(text)
        ""
    catch problem
        sprint(showerror, problem)
    end

    #then
    @test occursin("line 3", message)
    return nothing
end

function shouldSayWhichKeyHasTheWrongKindOfValue()
    #given
    d = read_toml("height = \"tall\"\n")

    #when
    message = try
        number_at(d, "height")
        ""
    catch problem
        sprint(showerror, problem)
    end

    #then
    @test occursin("height", message)
    return nothing
end

toml_reader_tests = [
    shouldReadTheTomlThatPuzzleFilesUse,
    shouldGiveTheDefaultForWhatIsNotThere,
    shouldSayOnWhichLineTheTomlIsWrong,
    shouldSayWhichKeyHasTheWrongKindOfValue,
]
