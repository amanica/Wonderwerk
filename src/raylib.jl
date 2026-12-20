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

struct AutomationEvent
    frame::Cuint
    type::Cuint
    params::NTuple{4,Cint}
end

const LEFT = 0
const RIGHT = 1
const SPACE = 32
const ESCAPE = 256
const NO_KEY = 0
const ARROW = 0
const HAND = 4
const SMOOTH_EDGES = 0x20
const WAIT_FOR_SCREEN = 0x40
const WARNINGS_ONLY = 4

function open_window(width, height, title::String)
    @ccall libraylib.SetTraceLogLevel(WARNINGS_ONLY::Cint)::Cvoid
    @ccall libraylib.SetConfigFlags((SMOOTH_EDGES | WAIT_FOR_SCREEN)::Cuint)::Cvoid
    @ccall libraylib.InitWindow(width::Cint, height::Cint, title::Cstring)::Cvoid
    # Escape goes back to the quests instead of closing the window.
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

function start_frame(background::Color)
    @ccall libraylib.BeginDrawing()::Cvoid
    @ccall libraylib.ClearBackground(background::Color)::Cvoid
    return nothing
end

end_frame() = @ccall libraylib.EndDrawing()::Cvoid

line(from::Point, to::Point, width, color::Color) = @ccall libraylib.DrawLineEx(
    Vector2(from)::Vector2, Vector2(to)::Vector2, width::Cfloat, color::Color
)::Cvoid
disc(at::Point, radius, color::Color) =
    @ccall libraylib.DrawCircleV(Vector2(at)::Vector2, radius::Cfloat, color::Color)::Cvoid
text(words::String, x, y, size, color::Color) = @ccall libraylib.DrawText(
    words::Cstring, round(Cint, x)::Cint, round(Cint, y)::Cint, size::Cint, color::Color
)::Cvoid

box(x, y, width, height, color::Color) = @ccall libraylib.DrawRectangle(
    round(Cint, x)::Cint, round(Cint, y)::Cint, round(Cint, width)::Cint, round(Cint, height)::Cint, color::Color
)::Cvoid
text_width(words::String, size) =
    @ccall libraylib.MeasureText(words::Cstring, size::Cint)::Cint
cursor(shape) = @ccall libraylib.SetMouseCursor(shape::Cint)::Cvoid

function mouse()
    at = @ccall libraylib.GetMousePosition()::Vector2
    return Point(at.x, at.y)
end
is_pressed(button) = @ccall libraylib.IsMouseButtonPressed(button::Cint)::Bool
is_released(button) = @ccall libraylib.IsMouseButtonReleased(button::Cint)::Bool
is_key_pressed(key) = @ccall libraylib.IsKeyPressed(key::Cint)::Bool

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

end
