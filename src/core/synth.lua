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
--   layers   instead of the above: a list of such tables started together
--            and mixed (volume scales the mix)
local rng = require("src.core.rng")

local Synth = {}

local TWO_PI = 2 * math.pi

-- Waveforms at phase 0..1: function(phase, duty, noiseValue).
local OSC = {
    square = function(phase, duty)
        return phase < duty and 1 or -1
    end,
    saw = function(phase)
        return phase * 2 - 1
    end,
    triangle = function(phase)
        return phase < 0.5 and phase * 4 - 1 or 3 - phase * 4
    end,
    sine = function(phase)
        return math.sin(phase * TWO_PI)
    end,
    noise = function(_, _, noiseValue)
        return noiseValue
    end,
}

local function waveform(wave)
    return OSC[wave] or error("unknown wave " .. tostring(wave))
end

-- One sample of a waveform at phase 0..1 (also used by src/core/music.lua).
function Synth.oscillator(wave, phase, duty, noiseValue)
    return waveform(wave)(phase, duty, noiseValue)
end

function Synth.length(p)
    if p.layers then
        local n = 0
        for _, layer in ipairs(p.layers) do
            n = math.max(n, Synth.length(layer))
        end
        return n
    end
    return (p.attack or 0) + (p.sustain or 0) + (p.decay or 0)
end

-- Several layers started together and mixed, scaled by the preset's
-- volume and clamped (impacts: a tone and a noise burst at once).
local function renderLayers(p, rate)
    local out = {}
    for _, layer in ipairs(p.layers) do
        for i, v in ipairs(Synth.render(layer, rate)) do
            out[i] = (out[i] or 0) + v
        end
    end
    local volume = p.volume or 1
    for i = 1, #out do
        out[i] = math.max(-1, math.min(1, out[i] * volume))
    end
    return out
end

function Synth.render(p, rate)
    if p.layers then
        return renderLayers(p, rate)
    end
    local attack, sustain, decay = p.attack or 0, p.sustain or 0, p.decay or 0
    local n = math.max(1, math.floor(Synth.length(p) * rate))
    local random = rng.mulberry32(p.seed or 1)
    local duty, volume, slide = p.duty or 0.5, p.volume or 1, p.slide or 0
    local samples = {}
    local phase, noiseValue = 0, random() * 2 - 1
    -- Per sample: the phase step slides by a constant factor, the arp
    -- switches on a sample count, the envelope works in samples.
    local step, grow = p.freq / rate, 2 ^ (slide / rate)
    local arp, k, mult, switchAt = p.arp, 1, 1, math.huge
    if arp then
        mult, switchAt = arp.steps[1], arp.interval * rate
    end
    local attackN, holdN = attack * rate, (attack + sustain) * rate
    local decayN = math.max(decay, 1e-6) * rate
    local osc, floor = waveform(p.wave), math.floor
    for i = 0, n - 1 do
        if i >= switchAt and k < #arp.steps then
            k = k + 1
            mult, switchAt = arp.steps[k], k * arp.interval * rate
        end
        phase = phase + step * mult
        step = step * grow
        if phase >= 1 then
            phase = phase - floor(phase)
            noiseValue = random() * 2 - 1
        end
        local env
        if i < attackN then
            env = i / attackN
        elseif i < holdN then
            env = 1
        else
            env = 1 - (i - holdN) / decayN
            env = env > 0 and env or 0
        end
        samples[i + 1] = osc(phase, duty, noiseValue) * env * volume
    end
    return samples
end

return Synth
