-- Tiny sfxr-style synth. Renders a parameter table into float samples
-- in [-1, 1]; src/engine/audio/sfx.lua turns them into LÖVE SoundData.
--
-- params:
--   wave     "square" | "saw" | "triangle" | "sine" | "noise"
--   freq     start frequency in Hz
--   slide    pitch slide in octaves per second (negative = down)
--   duty     square duty cycle (0..1)
--   attack, sustain, decay   envelope segments in seconds
--   volume   0..1
--   arp      optional { steps = { 1, 1.5, 2 }, interval = 0.08 }: frequency
--            multipliers switched every interval (jingles)
--   seed     noise seed
local rng = require("src.core.rng")

local Synth = {}

-- One sample of a waveform at phase 0..1 (also used by src/core/music.lua).
function Synth.oscillator(wave, phase, duty, noiseValue)
    if wave == "square" then
        return phase < duty and 1 or -1
    elseif wave == "saw" then
        return phase * 2 - 1
    elseif wave == "triangle" then
        return phase < 0.5 and phase * 4 - 1 or 3 - phase * 4
    elseif wave == "sine" then
        return math.sin(phase * 2 * math.pi)
    elseif wave == "noise" then
        return noiseValue
    end
    error("unknown wave " .. tostring(wave))
end

function Synth.length(p)
    return (p.attack or 0) + (p.sustain or 0) + (p.decay or 0)
end

function Synth.render(p, rate)
    local attack, sustain, decay = p.attack or 0, p.sustain or 0, p.decay or 0
    local n = math.max(1, math.floor(Synth.length(p) * rate))
    local random = rng.mulberry32(p.seed or 1)
    local duty, volume, slide = p.duty or 0.5, p.volume or 1, p.slide or 0
    local samples = {}
    local phase, noiseValue = 0, random() * 2 - 1
    for i = 0, n - 1 do
        local t = i / rate
        local freq = p.freq * 2 ^ (slide * t)
        if p.arp then
            local step = math.min(#p.arp.steps, math.floor(t / p.arp.interval) + 1)
            freq = freq * p.arp.steps[step]
        end
        phase = phase + freq / rate
        if phase >= 1 then
            phase = phase - math.floor(phase)
            noiseValue = random() * 2 - 1
        end
        local env
        if t < attack then
            env = t / attack
        elseif t < attack + sustain then
            env = 1
        else
            env = math.max(0, 1 - (t - attack - sustain) / math.max(decay, 1e-6))
        end
        samples[i + 1] = Synth.oscillator(p.wave, phase, duty, noiseValue) * env * volume
    end
    return samples
end

return Synth
