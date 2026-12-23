# Pictures drawn as SVG are rendered to PNG while the game compiles, and kept in a cache named after
# each drawing's contents, so that only new or changed ones are rendered. See docs/src/40-pictures.md.

const PICTURES = normpath(joinpath(@__DIR__, "..", "pictures"))
const PICTURE_CACHE = joinpath(PICTURES, "cache")

"    cached_picture(svg, width)\n\nWhere the PNG of a drawing at that width is kept."
function cached_picture(svg::String, width::Int)
    name = first(splitext(basename(svg)))
    return joinpath(PICTURE_CACHE, string(name, "-", width, "-", string(hash(read(svg)); base=16), ".png"))
end

"    rendered(drawings)\n\nThe PNG bytes of each SVG drawing at its width, given as `svg => width`; renders the new ones."
function rendered(drawings::Vector{Pair{String,Int}})
    missing = String[]
    for (svg, width) in drawings
        include_dependency(svg)
        png = cached_picture(svg, width)
        isfile(png) || append!(missing, [svg, png, string(width)])
    end
    if !isempty(missing)
        # Not julia_cmd(): while precompiling, it forbids compiling Librsvg_jll on first use.
        # Precompiling also sets the load path for itself, which would hide the pictures project.
        program = joinpath(Sys.BINDIR, Base.julia_exename())
        julia = addenv(
            `$program --startup-file=no --project=$PICTURES`,
            "JULIA_LOAD_PATH" => nothing,
            "JULIA_PROJECT" => nothing,
        )
        run(`$julia -e 'using Pkg; Pkg.instantiate(; io=devnull)'`)
        run(`$julia $(joinpath(PICTURES, "render.jl")) $missing`)
    end
    return [read(cached_picture(svg, width)) for (svg, width) in drawings]
end

# Backgrounds are as wide as twice the usual level, which keeps them sharp when zoomed in.
const BACKGROUND_WIDTH = 1800
# Wide enough for a large prop seen up close.
const PROP_WIDTH = 480

"    drawings(puzzles, kind)\n\nEach adventure's drawings of a kind, `backgrounds` or `props`, by name: `adventure/name` => path."
function drawings(puzzles::String, kind::String)
    found = Dict{String,String}()
    for adventure in readdir(puzzles)
        folder = joinpath(puzzles, adventure, kind)
        isdir(folder) || continue
        include_dependency(folder)
        for file in readdir(folder)
            endswith(file, ".svg") && (found["$adventure/$(first(splitext(file)))"] = joinpath(folder, file))
        end
    end
    return found
end

"    drawn_width(svg)\n\nThe width the SVG file says it has, or 0 if it says none."
function drawn_width(svg::String)
    found = match(r"<svg[^>]*?\swidth=\"(\d+)", read(svg, String))
    return found === nothing ? 0 : parse(Int, found[1])
end

# At least `width`, or wider for a drawing made wider, such as a wire across a whole level.
function read_drawings(kind::String, width::Int)
    found = drawings(normpath(joinpath(@__DIR__, "..", "adventures")), kind)
    names = sort!(collect(keys(found)))
    pngs = rendered([found[name] => max(width, drawn_width(found[name])) for name in names])
    return Dict{String,Vector{UInt8}}(zip(names, pngs))
end

"The pictures that can be drawn behind a level, by `adventure/name`, from each adventure's backgrounds folder."
const BACKGROUND_PICTURES = read_drawings("backgrounds", BACKGROUND_WIDTH)

"The pictures of props, by `adventure/name`, from each adventure's props folder."
const PROP_PICTURES = read_drawings("props", PROP_WIDTH)

"The window's icon, from the same drawing as the menu's."
const ICON_PICTURE = only(rendered([normpath(joinpath(@__DIR__, "..", "packaging", "wonderwerk.svg")) => 64]))
