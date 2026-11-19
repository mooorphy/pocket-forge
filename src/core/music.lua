-- Music loops and ambience beds, rendered into float samples in [-1, 1].
-- The songs belong to the game; this module only renders them. Rendering
-- is incremental (Music.renderer, Music.ambienceRenderer) so the engine can
-- spread it over the first frames instead of blocking the start.
--
-- Song:
--   {
--       bpm = 96,
--       stepsPerBeat = 4,  -- default 4: one step is a sixteenth note
--       gate = 0.9,        -- default 0.9: part of its length a note sounds
--       tracks = {
--           { wave = "square", volume = 0.15, duty = 0.25,
--             notes = "A4 - C5 . E5 - - ." },
--       },
--       drums = { kick = "x . . . x . . .", snare = ". . x .", hat = ". x" },
--   }
-- One token per step: a note ("C4", "F#3", "Bb5"), "-" holds the previous
-- note one more step, "." is a rest; drums use "x" for a hit. The loop is
-- as long as the longest pattern; shorter patterns repeat and must divide
-- it. Note tails that run past the loop end wrap to its start, so the loop
-- is seamless.
--
-- Ambience: brown noise with slow swells (wind, rumble) plus optional short
-- chirp bursts (crickets, birds):
--   {
--       seconds = 8, seed = 1,
--       noise = { volume = 1.5, swells = 2, depth = 0.45 },
--       chirps = { count = 6, freq = 4200, pulses = 3, pulse = 0.018,
--                  gap = 0.03, volume = 0.05 },
--   }
local rng = require("src.core.rng")
local Synth = require("src.core.synth")

local floor, min, max, sin, pi = math.floor, math.min, math.max, math.sin, math.pi

local Music = {}

local NOTE = { C = 0, D = 2, E = 4, F = 5, G = 7, A = 9, B = 11 }
local WAVES = { square = true, saw = true, triangle = true, sine = true, noise = true }
local NOISE_N = 4096
local LN2 = math.log(2)

-- Drum kit: one short sound per drum name.
local DRUMS = {
    kick = { wave = "sine", freq = 120, slide = -4, length = 0.12, volume = 0.4 },
    snare = { wave = "noise", length = 0.12, volume = 0.18 },
    hat = { wave = "noise", length = 0.03, volume = 0.06 },
}

-- "A4" -> 69 (MIDI); nil for anything else.
function Music.midi(token)
    local letter, accidental, octave = token:match("^([A-G])([#b]?)(%-?%d)$")
    if not letter then
        return nil
    end
    local shift = accidental == "#" and 1 or (accidental == "b" and -1 or 0)
    return (tonumber(octave) + 1) * 12 + NOTE[letter] + shift
end

local function hz(midi)
    return 440 * 2 ^ ((midi - 69) / 12)
end

local function tokens(pattern)
    local list = {}
    for tok in pattern:gmatch("%S+") do
        list[#list + 1] = tok
    end
    return list
end

-- Steps of a note pattern -> { step, steps, midi } (0-based steps).
local function parseNotes(pattern, where)
    local list, notes = tokens(pattern), {}
    for i, tok in ipairs(list) do
        if tok == "-" then
            local last = notes[#notes]
            if not last or last.step + last.steps ~= i - 1 then
                error(("%s step %d: '-' without a note to hold"):format(where, i))
            end
            last.steps = last.steps + 1
        elseif tok ~= "." then
            local midi = Music.midi(tok)
            if not midi then
                error(("%s step %d: bad note %q"):format(where, i, tok))
            end
            notes[#notes + 1] = { step = i - 1, steps = 1, midi = midi }
        end
    end
    return notes, #list
end

local function parseHits(pattern, where)
    local list, hits = tokens(pattern), {}
    for i, tok in ipairs(list) do
        if tok == "x" then
            hits[#hits + 1] = i - 1
        elseif tok ~= "." then
            error(("%s step %d: expected x or ., got %q"):format(where, i, tok))
        end
    end
    return hits, #list
end

local function noiseTable(seed)
    local random, t = rng.mulberry32(seed), {}
    for i = 1, NOISE_N do
        t[i] = random() * 2 - 1
    end
    return t
end

-- Phase 0..1 of an event at sample offset i. Closed form, so a segment can
-- start anywhere and chunk sizes never change the output.
local function phaseAt(ev, i, rate)
    local t = i / rate
    local cycles
    if ev.slide == 0 then
        cycles = ev.freq * t
    else
        cycles = ev.freq * (2 ^ (ev.slide * t) - 1) / (ev.slide * LN2)
    end
    return cycles - floor(cycles)
end

local function envelope(ev, i)
    if ev.hit then
        local k = 1 - i / ev.len
        return k * k
    end
    local env = 1
    if i < ev.attack then
        env = i / ev.attack
    elseif i > ev.len - ev.release then
        env = (ev.len - i) / ev.release
    end
    return env * (1 - 0.35 * i / ev.len)
end

-- Adds `count` samples of ev, from its offset `off`, into buf at output
-- index `at` (0-based).
local function renderEvent(buf, ev, at, off, count, rate, noise)
    local wave, duty, volume = ev.wave, ev.duty, ev.volume
    for j = 0, count - 1 do
        local i = off + j
        local v
        if wave == "noise" then
            v = noise[(ev.noiseBase + i) % NOISE_N + 1]
        else
            v = Synth.oscillator(wave, phaseAt(ev, i, rate), duty)
        end
        local k = at + j + 1
        buf[k] = buf[k] + v * envelope(ev, i) * volume
    end
end

local function newEvent(fields, total)
    fields.len = max(1, min(fields.len, total))
    fields.slide = fields.slide or 0
    fields.duty = fields.duty or 0.5
    return fields
end

-- Splits events at the loop end into output segments.
local function segments(events, total)
    local list = {}
    for _, ev in ipairs(events) do
        local stop = ev.start + ev.len
        list[#list + 1] = { ev = ev, from = ev.start, to = min(stop, total), off = 0 }
        if stop > total then
            list[#list + 1] = { ev = ev, from = 0, to = stop - total, off = total - ev.start }
        end
    end
    return list
end

local Renderer = {}
Renderer.__index = Renderer

-- Renders up to maxSamples more samples. Returns true when complete.
function Renderer:run(maxSamples)
    if self.pos < self.total then
        local a = self.pos
        local b = min(self.total, a + maxSamples)
        self:fill(a, b)
        self.pos = b
    end
    return self.pos >= self.total
end

function Renderer:done()
    return self.pos >= self.total
end

local function newRenderer(total, fill)
    return setmetatable({ total = total, pos = 0, samples = {}, fill = fill }, Renderer)
end

local function clamp(buf, a, b)
    for k = a + 1, b do
        buf[k] = max(-1, min(1, buf[k]))
    end
end

-- Song loop length in steps and the parsed patterns.
local function parseSong(song)
    if type(song.bpm) ~= "number" or song.bpm <= 0 then
        error("song: bpm must be a positive number")
    end
    local parts, steps = {}, 0
    for i, track in ipairs(song.tracks or {}) do
        local where = ("song track %d"):format(i)
        if not WAVES[track.wave] then
            error(("%s: unknown wave %q"):format(where, tostring(track.wave)))
        end
        local notes, len = parseNotes(track.notes or "", where)
        parts[#parts + 1] = { track = track, notes = notes, len = len, where = where }
        steps = max(steps, len)
    end
    local drumNames = {}
    for name in pairs(song.drums or {}) do
        drumNames[#drumNames + 1] = name
    end
    table.sort(drumNames)
    for _, name in ipairs(drumNames) do
        local where = ("song drum %s"):format(name)
        if not DRUMS[name] then
            error(("%s: unknown drum (kick, snare, hat)"):format(where))
        end
        local hits, len = parseHits(song.drums[name], where)
        parts[#parts + 1] = { drum = DRUMS[name], hits = hits, len = len, where = where }
        steps = max(steps, len)
    end
    if steps == 0 then
        error("song: no steps")
    end
    for _, part in ipairs(parts) do
        if part.len == 0 or steps % part.len ~= 0 then
            error(("%s: %d steps do not divide the loop of %d"):format(part.where, part.len, steps))
        end
    end
    return parts, steps
end

function Music.renderer(song, rate)
    local parts, steps = parseSong(song)
    local stepLen = 60 / song.bpm / (song.stepsPerBeat or 4) * rate
    local total = floor(steps * stepLen)
    local gate = song.gate or 0.9
    local events = {}
    for p, part in ipairs(parts) do
        for rep = 0, steps / part.len - 1 do
            local base = rep * part.len
            if part.notes then
                local t = part.track
                for _, n in ipairs(part.notes) do
                    local len = floor(n.steps * stepLen * gate)
                    events[#events + 1] = newEvent({
                        start = floor((base + n.step) * stepLen),
                        len = len,
                        freq = hz(n.midi),
                        wave = t.wave,
                        volume = t.volume or 0.2,
                        duty = t.duty,
                        attack = 0.005 * rate,
                        release = min(len * 0.4, 0.05 * rate),
                        noiseBase = p * 977,
                    }, total)
                end
            else
                local d = part.drum
                for _, step in ipairs(part.hits) do
                    events[#events + 1] = newEvent({
                        start = floor((base + step) * stepLen),
                        len = floor(d.length * rate),
                        freq = d.freq or 0,
                        slide = d.slide,
                        wave = d.wave,
                        volume = d.volume,
                        hit = true,
                        noiseBase = (base + step) * 131,
                    }, total)
                end
            end
        end
    end
    local segs = segments(events, total)
    local noise = noiseTable(17)
    return newRenderer(total, function(self, a, b)
        local buf = self.samples
        for k = a + 1, b do
            buf[k] = 0
        end
        for _, s in ipairs(segs) do
            local lo, hi = max(a, s.from), min(b, s.to)
            if lo < hi then
                renderEvent(buf, s.ev, lo, s.off + lo - s.from, hi - lo, rate, noise)
            end
        end
        clamp(buf, a, b)
    end)
end

function Music.ambienceRenderer(params, rate)
    local total = floor((params.seconds or 8) * rate)
    local fade = min(floor(rate * 0.5), floor(total / 2))
    local random = rng.mulberry32(params.seed or 1)
    local noise = params.noise or {}
    local gain, swells, depth = noise.volume or 0, noise.swells or 1, noise.depth or 0
    local brown = 0
    local function nextNoise(i)
        brown = (brown + (random() * 2 - 1) * 0.02) * 0.997
        local swell = (1 - depth) + depth * sin(i / total * 2 * pi * swells)
        return brown * swell * gain
    end
    -- Chirp bursts: { start sample, freq }, placed so they end before the loop.
    local c = params.chirps
    local bursts = {}
    if c then
        local burstLen = floor((c.pulses * (c.pulse + c.gap)) * rate)
        for i = 1, c.count do
            bursts[i] = {
                start = floor(random() * max(1, total - burstLen)),
                freq = c.freq * (0.95 + random() * 0.1),
            }
        end
    end
    local function addChirps(buf, a, b)
        local pulseLen = floor(c.pulse * rate)
        local period = floor((c.pulse + c.gap) * rate)
        for _, burst in ipairs(bursts) do
            for p = 0, c.pulses - 1 do
                local from = burst.start + p * period
                local lo, hi = max(a, from), min(b, from + pulseLen)
                for k = lo, hi - 1 do
                    local i = k - from
                    local env = sin(pi * i / pulseLen)
                    buf[k + 1] = buf[k + 1] + sin(2 * pi * burst.freq * i / rate) * env * c.volume
                end
            end
        end
    end
    return newRenderer(total, function(self, a, b)
        local buf = self.samples
        for k = a, b - 1 do
            local v = nextNoise(k)
            if k < fade then
                v = v * k / fade
            end
            buf[k + 1] = v
        end
        if c then
            addChirps(buf, a, b)
        end
        if b == total then
            -- Crossfade the noise tail into the head so the loop has no click.
            for k = 0, fade - 1 do
                buf[k + 1] = buf[k + 1] + nextNoise(total + k) * (1 - k / fade)
            end
            clamp(buf, 0, fade)
        end
        clamp(buf, max(a, fade), b)
    end)
end

local function complete(renderer)
    while not renderer:run(65536) do
    end
    return renderer.samples
end

-- Whole loop at once (tests, tools).
function Music.render(song, rate)
    return complete(Music.renderer(song, rate))
end

function Music.ambience(params, rate)
    return complete(Music.ambienceRenderer(params, rate))
end

return Music
