# Pictures are read while the package is compiled, so the game itself needs no files.

function read_picture(name::String)
    path = joinpath(@__DIR__, "..", "..", "pictures", name)
    include_dependency(path)
    return read(path)
end

const WOOD_PICTURE = read_picture("wood.png")
const STEEL_PICTURE = read_picture("steel.png")

struct Textures
    wood::Raylib.Texture
    steel::Raylib.Texture
    backgrounds::Dict{String,Raylib.Texture}
    props::Dict{String,Raylib.Texture}
end
Textures() = Textures(
    Raylib.load_texture(WOOD_PICTURE),
    Raylib.load_texture(STEEL_PICTURE),
    Dict{String,Raylib.Texture}(name => Raylib.load_texture(png) for (name, png) in BACKGROUND_PICTURES),
    Dict{String,Raylib.Texture}(name => Raylib.load_texture(png) for (name, png) in PROP_PICTURES),
)
