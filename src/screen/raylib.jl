# The few raylib functions the game uses. Nothing outside this file calls the C library.
module Raylib

using ..Wonderwerk: Point, libraylib

struct Vector2
    x::Cfloat
    y::Cfloat
end
Vector2(p::Point) = Vector2(p.x, p.y)

struct Color
    red::UInt8
    green::UInt8
    blue::UInt8
    alpha::UInt8
end

struct Wave
    frames::Cuint
    rate::Cuint
    bits::Cuint
    channels::Cuint
    data::Ptr{Cvoid}
end

struct Sound
    buffer::Ptr{Cvoid}
    processor::Ptr{Cvoid}
    rate::Cuint
    bits::Cuint
    channels::Cuint
    frames::Cuint
end

struct Image
    data::Ptr{Cvoid}
    width::Cint
    height::Cint
    mipmaps::Cint
    format::Cint
end

struct Texture
    id::Cuint
    width::Cint
    height::Cint
    mipmaps::Cint
    format::Cint
end

struct Rectangle
    x::Cfloat
    y::Cfloat
    width::Cfloat
    height::Cfloat
end

struct Camera
    offset::Vector2
    target::Vector2
    rotation::Cfloat
    zoom::Cfloat
end

struct AutomationEvent
    frame::Cuint
    type::Cuint
    params::NTuple{4,Cint}
end

const LEFT = 0
const RIGHT = 1
const SPACE = 32
const ESCAPE = 256
const BACKSPACE = 259
const ENTER = 257
const KEYPAD_ENTER = 335
const TAB = 258
const DELETE = 261
const F1 = 290
const RIGHT_ARROW = 262
const LEFT_ARROW = 263
const DOWN_ARROW = 264
const UP_ARROW = 265
const LEFT_SHIFT = 340
const LEFT_CONTROL = 341
const RIGHT_SHIFT = 344
const RIGHT_CONTROL = 345
const NO_KEY = 0
const ARROW = 0
const HAND = 4
const RESIZABLE = 0x04
const SMOOTH_EDGES = 0x20
const WAIT_FOR_SCREEN = 0x40
const WARNINGS_ONLY = 4
const SMOOTH = 1
const UNTINTED = Color(255, 255, 255, 255)

const WINDOW_OPENED = Ref(false)
had_window() = WINDOW_OPENED[]

function open_window(width, height, least_width, least_height, title::String)
    @ccall libraylib.SetTraceLogLevel(WARNINGS_ONLY::Cint)::Cvoid
    # Smooth edges take four times as long when the processor draws instead of a graphics card.
    draws_on_processor = !isempty(get(ENV, "LIBGL_ALWAYS_SOFTWARE", ""))
    edges = draws_on_processor ? 0x00 : SMOOTH_EDGES
    @ccall libraylib.SetConfigFlags((RESIZABLE | edges | WAIT_FOR_SCREEN)::Cuint)::Cvoid
    @ccall libraylib.InitWindow(width::Cint, height::Cint, title::Cstring)::Cvoid
    is_window_ready() || return nothing
    WINDOW_OPENED[] = true
    @ccall libraylib.SetWindowMinSize(least_width::Cint, least_height::Cint)::Cvoid
    # Escape goes back to the puzzles instead of closing the window.
    @ccall libraylib.SetExitKey(NO_KEY::Cint)::Cvoid
    @ccall libraylib.InitAudioDevice()::Cvoid
    return nothing
end

function close_window()
    @ccall libraylib.CloseAudioDevice()::Cvoid
    @ccall libraylib.CloseWindow()::Cvoid
    return nothing
end

is_window_ready() = @ccall libraylib.IsWindowReady()::Bool
should_close() = @ccall libraylib.WindowShouldClose()::Bool
frame_seconds() = Float64(@ccall libraylib.GetFrameTime()::Cfloat)

maximize_window() = @ccall libraylib.MaximizeWindow()::Cvoid
window_size() = Point(
    @ccall(libraylib.GetScreenWidth()::Cint), @ccall(libraylib.GetScreenHeight()::Cint)
)

function start_frame(background::Color)
    @ccall libraylib.BeginDrawing()::Cvoid
    @ccall libraylib.ClearBackground(background::Color)::Cvoid
    return nothing
end

end_frame() = @ccall libraylib.EndDrawing()::Cvoid

line(from::Point, to::Point, width, color::Color) = @ccall libraylib.DrawLineEx(
    Vector2(from)::Vector2, Vector2(to)::Vector2, width::Cfloat, color::Color
)::Cvoid
# Raylib draws only corners given anticlockwise on the screen.
triangle(a::Point, b::Point, c::Point, color::Color) = @ccall libraylib.DrawTriangle(
    Vector2(a)::Vector2, Vector2(b)::Vector2, Vector2(c)::Vector2, color::Color
)::Cvoid
disc(at::Point, radius, color::Color) =
    @ccall libraylib.DrawCircleV(Vector2(at)::Vector2, radius::Cfloat, color::Color)::Cvoid
text(words::String, x, y, size, color::Color) = @ccall libraylib.DrawText(
    words::Cstring, round(Cint, x)::Cint, round(Cint, y)::Cint, size::Cint, color::Color
)::Cvoid

box(x, y, width, height, color::Color) = @ccall libraylib.DrawRectangle(
    round(Cint, x)::Cint, round(Cint, y)::Cint, round(Cint, width)::Cint, round(Cint, height)::Cint, color::Color
)::Cvoid
# Raylib wants the corner `radius` as a share of the shorter side.
function rounded_box(x, y, width, height, radius, color::Color)
    roundness = min(1.0, 2 * radius / max(1.0, min(width, height)))
    @ccall libraylib.DrawRectangleRounded(
        Rectangle(x, y, width, height)::Rectangle, roundness::Cfloat, 8::Cint, color::Color
    )::Cvoid
    return nothing
end
text_width(words::String, size) =
    @ccall libraylib.MeasureText(words::Cstring, size::Cint)::Cint
cursor(shape) = @ccall libraylib.SetMouseCursor(shape::Cint)::Cvoid

# Everything drawn between these two is enlarged by `zoom` and then moved by `by`.
start_shift(by::Point, zoom=1) = @ccall libraylib.BeginMode2D(
    Camera(Vector2(by), Vector2(0, 0), 0, zoom)::Camera
)::Cvoid
end_shift() = @ccall libraylib.EndMode2D()::Cvoid

# Nothing is drawn outside the box between these two.
start_clip(x, y, width, height) = @ccall libraylib.BeginScissorMode(
    round(Cint, x)::Cint, round(Cint, y)::Cint, round(Cint, width)::Cint, round(Cint, height)::Cint
)::Cvoid
end_clip() = @ccall libraylib.EndScissorMode()::Cvoid

# The picture in a PNG file's bytes as the window's icon, such as in the taskbar.
function set_window_icon(png::Vector{UInt8})
    image = @ccall libraylib.LoadImageFromMemory(
        ".png"::Cstring, png::Ptr{UInt8}, length(png)::Cint
    )::Image
    @ccall libraylib.SetWindowIcon(image::Image)::Cvoid
    @ccall libraylib.UnloadImage(image::Image)::Cvoid
    return nothing
end

# Needs an open window.
function load_texture(png::Vector{UInt8})
    image = @ccall libraylib.LoadImageFromMemory(
        ".png"::Cstring, png::Ptr{UInt8}, length(png)::Cint
    )::Image
    texture = @ccall libraylib.LoadTextureFromImage(image::Image)::Texture
    @ccall libraylib.UnloadImage(image::Image)::Cvoid
    @ccall libraylib.SetTextureFilter(texture::Texture, SMOOTH::Cint)::Cvoid
    return texture
end

# Draws the part `from` of the texture over the rectangle `to`, tinted.
picture(texture::Texture, from::Rectangle, to::Rectangle, tint::Color) =
    @ccall libraylib.DrawTexturePro(
        texture::Texture, from::Rectangle, to::Rectangle, Vector2(0, 0)::Vector2, 0.0::Cfloat, tint::Color
    )::Cvoid

# Draws the texture over `to` turned by `degrees` clockwise around the middle of `to`.
function turned_picture(texture::Texture, from::Rectangle, to::Rectangle, tint::Color, degrees::Real)
    around = Rectangle(to.x + to.width / 2, to.y + to.height / 2, to.width, to.height)
    @ccall libraylib.DrawTexturePro(
        texture::Texture, from::Rectangle, around::Rectangle, Vector2(to.width / 2, to.height / 2)::Vector2,
        degrees::Cfloat, tint::Color
    )::Cvoid
    return nothing
end

# Draws a strip with its middle at `at`. The picture repeats along the strip.
function strip(texture::Texture, at::Point, angle, length, thickness)
    shown = length * texture.height / thickness
    @ccall libraylib.DrawTexturePro(
        texture::Texture,
        Rectangle(0, 0, shown, texture.height)::Rectangle,
        Rectangle(at.x, at.y, length, thickness)::Rectangle,
        Vector2(length / 2, thickness / 2)::Vector2,
        rad2deg(angle)::Cfloat,
        UNTINTED::Color,
    )::Cvoid
    return nothing
end

function mouse()
    at = @ccall libraylib.GetMousePosition()::Vector2
    return Point(at.x, at.y)
end
is_pressed(button) = @ccall libraylib.IsMouseButtonPressed(button::Cint)::Bool
is_down(button) = @ccall libraylib.IsMouseButtonDown(button::Cint)::Bool
is_released(button) = @ccall libraylib.IsMouseButtonReleased(button::Cint)::Bool
is_key_down(key) = @ccall libraylib.IsKeyDown(key::Cint)::Bool
function wheel()
    turned = @ccall libraylib.GetMouseWheelMoveV()::Vector2
    return Point(turned.x, turned.y)
end
is_key_pressed(key) = @ccall libraylib.IsKeyPressed(key::Cint)::Bool
# The next letter typed, as a code point, or 0 when there is none left.
char_pressed() = Int(@ccall libraylib.GetCharPressed()::Cint)

has_sound() = @ccall libraylib.IsAudioDeviceReady()::Bool
play(sound::Sound) = @ccall libraylib.PlaySound(sound::Sound)::Cvoid
is_playing(sound::Sound) = @ccall libraylib.IsSoundPlaying(sound::Sound)::Bool

function load_sound(wav::Vector{UInt8})
    wave = @ccall libraylib.LoadWaveFromMemory(
        ".wav"::Cstring, wav::Ptr{UInt8}, length(wav)::Cint
    )::Wave
    sound = @ccall libraylib.LoadSoundFromWave(wave::Wave)::Sound
    @ccall libraylib.UnloadWave(wave::Wave)::Cvoid
    return sound
end

function save_picture(path::String)
    # raylib queues drawing until the frame ends; flush so the picture is complete.
    @ccall libraylib.rlDrawRenderBatchActive()::Cvoid
    image = @ccall libraylib.LoadImageFromScreen()::Image
    saved = @ccall libraylib.ExportImage(image::Image, path::Cstring)::Bool
    @ccall libraylib.UnloadImage(image::Image)::Cvoid
    return saved
end

# Pretend input, for the self-test.
inject(type, a=0, b=0) = @ccall libraylib.PlayAutomationEvent(
    AutomationEvent(0, type, (a, b, 0, 0))::AutomationEvent
)::Cvoid
pretend_key(key) = inject(2, key)
pretend_release(button) = inject(5, button)
pretend_press(button) = inject(6, button)
pretend_mouse(at::Point) = inject(7, round(Int, at.x), round(Int, at.y))

# In the browser.
open_url(url::String) = @ccall libraylib.OpenURL(url::Cstring)::Cvoid

end
