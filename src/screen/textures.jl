# Pictures are read while the package is compiled, so the game itself needs no files.

function read_picture(name::String)
    path = joinpath(@__DIR__, "..", "..", "pictures", name)
    include_dependency(path)
    return read(path)
end

const WOOD_PICTURE = read_picture("wood.png")
const STEEL_PICTURE = read_picture("steel.png")
# Made from packaging/wonderwerk.svg.
const ICON_PICTURE = read_picture("icon.png")

struct Textures
    wood::Raylib.Texture
    steel::Raylib.Texture
end
Textures() = Textures(Raylib.load_texture(WOOD_PICTURE), Raylib.load_texture(STEEL_PICTURE))
