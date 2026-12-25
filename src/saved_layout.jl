# A layout of the player's parts, kept in a file of its own with the level as it was then.

"A part as the player left it: one the puzzle lets them move, or one taken from the inventory."
struct SavedPart
    is_taken::Bool
    name::String
    x::Float64
    y::Float64
    angle::Float64
    # Only for a part that can be resized; 0 otherwise.
    length::Float64
end

struct SavedLayout
    file::String
    when::String
    hash::String
    is_solved::Bool
    is_crowned::Bool
    # Saved by itself when it solved the puzzle, rather than by the player.
    is_auto::Bool
    parts::Vector{SavedPart}
    # The puzzle's file as it was, so that the layout can still be tried after the puzzle changes.
    level::String
end

saved_length(part::Union{Ramp,Brick}) = part.length
saved_length(::Union{Ball,Seesaw}) = 0.0

part_line(part::SavedPart) = join(
    [part.is_taken ? "taken" : "moved", repr(part.name), string(part.x), string(part.y), string(part.angle), string(part.length)],
    " ",
)

function layout_text(layout::SavedLayout, title::String)
    lines = [
        "title $title",
        "puzzle $(layout.hash)",
        "saved $(layout.when)",
        "solved $(layout.is_solved ? "yes" : "no")",
        "crowned $(layout.is_crowned ? "yes" : "no")",
        "auto $(layout.is_auto ? "yes" : "no")",
    ]
    append!(lines, part_line.(layout.parts))
    push!(lines, "level")
    return join(lines, "\n") * "\n" * layout.level
end

const PART_LINE = r"^(moved|taken) \"((?:[^\"\\\\]|\\\\.)*)\" (\S+) (\S+) (\S+) (\S+)$"

"    read_layout(file)\n\nThe layout saved in `file`, or nothing when it cannot be read."
function read_layout(file::String)
    text = try
        read(file, String)
    catch
        return nothing
    end
    lines = split(text, '\n')
    values, parts = Dict{String,String}(), SavedPart[]
    for (k, line) in enumerate(lines)
        line = rstrip(line, '\r')
        if line == "level"
            level = join(lines[(k + 1):end], '\n')
            return SavedLayout(
                file, get(values, "saved", ""), get(values, "puzzle", ""), get(values, "solved", "") == "yes",
                get(values, "crowned", "") == "yes", get(values, "auto", "") == "yes", parts, level,
            )
        end
        found = match(PART_LINE, line)
        if found === nothing
            words = split(line, ' '; limit=2)
            values[String(words[1])] = length(words) == 2 ? String(words[2]) : ""
        else
            word(i) = String(something(found.captures[i]))
            number(i) = parse(Float64, word(i))
            push!(parts, SavedPart(word(1) == "taken", unescape_string(word(2)), number(3), number(4), number(5), number(6)))
        end
    end
    return nothing
end
