# Sounds are computed, so the game ships no sound files.

const SAMPLE_RATE = 44_100

fading_tone(t, pitch, start, fade) =
    t < start ? 0.0 : sin(2pi * pitch * (t - start)) * exp(-fade * (t - start))

loudness(sound::Sound, t::Float64) =
    if sound == KNOCK
        fading_tone(t, 190.0, 0.0, 45.0)
    elseif sound == CLACK
        # Higher and shorter than a knock, like two pieces of wood.
        (fading_tone(t, 620.0, 0.0, 70.0) + fading_tone(t, 1480.0, 0.0, 110.0)) / 2
    elseif sound == CRUMBLE
        # A few dull knocks that tumble over each other.
        sum(k -> fading_tone(t, 260.0 - 35.0 * k, 0.05 * k, 30.0), 0:4) / 2
    else
        fanfare(t)
    end

# Runs up, and ends on a long chord.
fanfare(t) =
    (
        fading_tone(t, 523.25, 0.0, 6.0) +
        fading_tone(t, 659.25, 0.13, 6.0) +
        fading_tone(t, 783.99, 0.26, 6.0) +
        fading_tone(t, 659.25, 0.45, 6.0) +
        fading_tone(t, 783.99, 0.58, 2.5) +
        fading_tone(t, 1046.5, 0.58, 2.5) +
        fading_tone(t, 1318.5, 0.58, 2.5)
    ) / 4

"The sound as the contents of a WAV file."
function wav(sound::Sound)
    seconds = sound == CHIME ? 2.0 : sound == CRUMBLE ? 0.4 : 0.12
    samples = Int16[
        round(Int16, 20_000 * loudness(sound, i / SAMPLE_RATE)) for i in 0:round(Int, seconds * SAMPLE_RATE)
    ]
    bytes = 2 * length(samples)
    # One write per value: a long mixed-type call cannot be trimmed.
    io = IOBuffer()
    write(io, "RIFF")
    write(io, UInt32(36 + bytes))
    write(io, "WAVEfmt ")
    write(io, UInt32(16))
    write(io, UInt16(1))
    write(io, UInt16(1))
    write(io, UInt32(SAMPLE_RATE))
    write(io, UInt32(2 * SAMPLE_RATE))
    write(io, UInt16(2))
    write(io, UInt16(16))
    write(io, "data")
    write(io, UInt32(bytes))
    write(io, samples)
    return take!(io)
end
