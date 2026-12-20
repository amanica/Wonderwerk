# Sounds are computed, so the game ships no sound files.

const SAMPLE_RATE = 44_100

fading_tone(t, pitch, start, fade) =
    t < start ? 0.0 : sin(2pi * pitch * (t - start)) * exp(-fade * (t - start))

loudness(sound::Sound, t::Float64) =
    if sound == KNOCK
        fading_tone(t, 190.0, 0.0, 45.0)
    else
        (fading_tone(t, 523.25, 0.0, 5.0) + fading_tone(t, 659.25, 0.12, 5.0) +
         fading_tone(t, 783.99, 0.24, 5.0)) / 3
    end

"The sound as the contents of a WAV file."
function wav(sound::Sound)
    seconds = sound == KNOCK ? 0.12 : 0.9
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
