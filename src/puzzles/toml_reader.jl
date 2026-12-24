# The part of TOML that puzzle files use, read into values of one concrete type: trimming cannot compile a
# reader that gives a Dict of Any, and the packaged game reads the puzzles kept with saved layouts.

@enum TomlKind TOML_TEXT TOML_NUMBER TOML_TRUTH TOML_LIST TOML_TABLE

struct TomlValue
    kind::TomlKind
    text::String
    number::Float64
    items::Vector{TomlValue}
    table::Dict{String,TomlValue}
end

TomlValue(kind::TomlKind; text="", number=0.0, items=TomlValue[], table=Dict{String,TomlValue}()) =
    TomlValue(kind, text, number, items, table)

mutable struct TomlText
    const bytes::Vector{UInt8}
    at::Int
end

const TOML_KIND_WORDS = Dict(
    TOML_TEXT => "text", TOML_NUMBER => "a number", TOML_TRUTH => "true or false", TOML_LIST => "a list",
    TOML_TABLE => "a table",
)

line_number(t::TomlText) = 1 + count(==(UInt8('\n')), view(t.bytes, 1:min(t.at, length(t.bytes)) - 1))
toml_error(t::TomlText, what::String) = error("line $(line_number(t)): $what")
peek_byte(t::TomlText) = t.at <= length(t.bytes) ? t.bytes[t.at] : 0x00
is_toml_space(b::UInt8) = b == UInt8(' ') || b == UInt8('\t') || b == UInt8('\r')
is_quote(b::UInt8) = b == UInt8('"') || b == UInt8('\'')
is_bare_key(b::UInt8) = isletter(Char(b)) || isdigit(Char(b)) || b == UInt8('_') || b == UInt8('-')
is_number_byte(b::UInt8) = isdigit(Char(b)) || b in codeunits("+-._eE")

function skip_spaces!(t::TomlText; lines::Bool=false)
    while t.at <= length(t.bytes)
        b = t.bytes[t.at]
        if is_toml_space(b) || (lines && b == UInt8('\n'))
            t.at += 1
        elseif b == UInt8('#')
            while t.at <= length(t.bytes) && t.bytes[t.at] != UInt8('\n')
                t.at += 1
            end
        else
            break
        end
    end
    return nothing
end

function expect!(t::TomlText, b::Char)
    peek_byte(t) == UInt8(b) || toml_error(t, "expected '$b'")
    t.at += 1
    return nothing
end

# Between 'single quotes' a backslash is only a backslash.
function read_quoted!(t::TomlText)
    quote_mark = peek_byte(t)
    t.at += 1
    out = UInt8[]
    while true
        b = peek_byte(t)
        (b == 0x00 || b == UInt8('\n')) && toml_error(t, "text without its closing quote")
        t.at += 1
        b == quote_mark && break
        if b == UInt8('\\') && quote_mark == UInt8('"')
            e = peek_byte(t)
            t.at += 1
            b = e == UInt8('n') ? UInt8('\n') : e == UInt8('t') ? UInt8('\t') : e
        end
        push!(out, b)
    end
    return String(out)
end

function read_key!(t::TomlText)
    skip_spaces!(t)
    is_quote(peek_byte(t)) && return read_quoted!(t)
    from = t.at
    while is_bare_key(peek_byte(t))
        t.at += 1
    end
    t.at == from && toml_error(t, "expected a name")
    return String(t.bytes[from:(t.at - 1)])
end

function read_number!(t::TomlText)
    from = t.at
    while is_number_byte(peek_byte(t))
        t.at += 1
    end
    word = replace(String(t.bytes[from:(t.at - 1)]), "_" => "")
    number = tryparse(Float64, word)
    number === nothing && toml_error(t, "expected a value")
    return TomlValue(TOML_NUMBER; number)
end

function read_word!(t::TomlText, word::String)
    last = t.at + ncodeunits(word) - 1
    last <= length(t.bytes) && String(t.bytes[(t.at):last]) == word || return false
    t.at = last + 1
    return true
end

function read_list!(t::TomlText)
    expect!(t, '[')
    items = TomlValue[]
    while true
        skip_spaces!(t; lines=true)
        peek_byte(t) == UInt8(']') && break
        push!(items, read_value!(t))
        skip_spaces!(t; lines=true)
        peek_byte(t) == UInt8(',') ? (t.at += 1) : peek_byte(t) == UInt8(']') || toml_error(t, "expected ',' or ']'")
    end
    t.at += 1
    return TomlValue(TOML_LIST; items)
end

function read_inline_table!(t::TomlText)
    expect!(t, '{')
    table = Dict{String,TomlValue}()
    while true
        skip_spaces!(t)
        peek_byte(t) == UInt8('}') && break
        read_pair!(t, table)
        skip_spaces!(t)
        peek_byte(t) == UInt8(',') ? (t.at += 1) : peek_byte(t) == UInt8('}') || toml_error(t, "expected ',' or '}'")
    end
    t.at += 1
    return TomlValue(TOML_TABLE; table)
end

function read_value!(t::TomlText)
    skip_spaces!(t)
    b = peek_byte(t)
    is_quote(b) && return TomlValue(TOML_TEXT; text=read_quoted!(t))
    b == UInt8('[') && return read_list!(t)
    b == UInt8('{') && return read_inline_table!(t)
    read_word!(t, "true") && return TomlValue(TOML_TRUTH; number=1.0)
    read_word!(t, "false") && return TomlValue(TOML_TRUTH)
    return read_number!(t)
end

function read_pair!(t::TomlText, table::Dict{String,TomlValue})
    key = read_key!(t)
    haskey(table, key) && toml_error(t, "\"$key\" a second time")
    skip_spaces!(t)
    expect!(t, '=')
    table[key] = read_value!(t)
    return nothing
end

function end_line!(t::TomlText)
    skip_spaces!(t)
    b = peek_byte(t)
    b == 0x00 || b == UInt8('\n') || toml_error(t, "expected the end of the line")
    return nothing
end

"    read_toml(text)\n\nThe table that `text`, in the part of TOML that puzzle files use, describes."
function read_toml(text::String)
    t = TomlText(Vector{UInt8}(codeunits(text)), 1)
    root = Dict{String,TomlValue}()
    current = root
    while true
        skip_spaces!(t; lines=true)
        peek_byte(t) == 0x00 && break
        if peek_byte(t) == UInt8('[')
            t.at += 1
            is_list = peek_byte(t) == UInt8('[')
            is_list && (t.at += 1)
            key = read_key!(t)
            expect!(t, ']')
            is_list && expect!(t, ']')
            current = Dict{String,TomlValue}()
            if is_list
                list = get!(() -> TomlValue(TOML_LIST), root, key)
                list.kind == TOML_LIST || toml_error(t, "\"$key\" is not a list of tables")
                push!(list.items, TomlValue(TOML_TABLE; table=current))
            else
                haskey(root, key) && toml_error(t, "[$key] a second time")
                root[key] = TomlValue(TOML_TABLE; table=current)
            end
        else
            read_pair!(t, current)
        end
        end_line!(t)
    end
    return TomlValue(TOML_TABLE; table=root)
end

has_key(d::TomlValue, key::String) = haskey(d.table, key)

function value_at(d::TomlValue, key::String, kind::TomlKind)
    haskey(d.table, key) || error("\"$key\" is missing")
    value = d.table[key]
    value.kind == kind || error("\"$key\" should be $(TOML_KIND_WORDS[kind])")
    return value
end

text_at(d::TomlValue, key::String) = value_at(d, key, TOML_TEXT).text
text_at(d::TomlValue, key::String, default::String) = has_key(d, key) ? text_at(d, key) : default
number_at(d::TomlValue, key::String) = value_at(d, key, TOML_NUMBER).number
number_at(d::TomlValue, key::String, default::Real) = has_key(d, key) ? number_at(d, key) : Float64(default)
whole_at(d::TomlValue, key::String, default::Int) = has_key(d, key) ? Int(number_at(d, key)) : default
truth_at(d::TomlValue, key::String, default::Bool) = has_key(d, key) ? value_at(d, key, TOML_TRUTH).number == 1 : default
list_at(d::TomlValue, key::String) = has_key(d, key) ? value_at(d, key, TOML_LIST).items : TomlValue[]
table_at(d::TomlValue, key::String) = has_key(d, key) ? value_at(d, key, TOML_TABLE) : TomlValue(TOML_TABLE)

function words_at(d::TomlValue, key::String)
    words = String[]
    for item in list_at(d, key)
        item.kind == TOML_TEXT || error("\"$key\" should be a list of text")
        push!(words, item.text)
    end
    return words
end

function point_at(d::TomlValue, key::String, default::Point)
    has_key(d, key) || return default
    items = list_at(d, key)
    (length(items) == 2 && all(item -> item.kind == TOML_NUMBER, items)) || error("\"$key\" should be [x, y]")
    return Point(items[1].number, items[2].number)
end
