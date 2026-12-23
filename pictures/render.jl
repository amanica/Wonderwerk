# Renders SVG drawings as PNG pictures, for src/pictures.jl while the game compiles. Takes triples:
#     julia --project=pictures pictures/render.jl drawing.svg picture.png width ...
using Librsvg_jll: rsvg_convert

for (svg, png, width) in Iterators.partition(ARGS, 3)
    mkpath(dirname(png))
    # Renamed once whole, so that a broken run leaves no half picture in the cache.
    part = png * ".part"
    run(`$(rsvg_convert()) --width $width --keep-aspect-ratio --output $part $svg`)
    mv(part, png; force=true)
end
