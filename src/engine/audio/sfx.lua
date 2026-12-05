-- Sound effects and looping tracks. Effects (src/core/synth.lua presets)
-- are rendered at load. Loops (src/core/music.lua songs and ambience beds)
-- are rendered in the background, in the order given: play mode calls
-- sfx.update() every frame, which renders pending loops within
-- config.audio.renderMsPerFrame and moves loop fades along, so the first
-- frame does not wait for the music. A loop switched on before it is
-- ready starts when it is. Every call is a no-op while nothing is loaded,
-- so game code may call sfx in headless modes too. Fades run on the
-- clock: audio never reaches screenshots or replays.
local hasFfi, ffi = pcall(require, "ffi")
local config = require("src.config")
local Music = require("src.core.music")
local Synth = require("src.core.synth")

local sfx = { sources = {}, loops = {}, pending = {} }

local floor = math.floor

-- 16-bit mono SoundData written through its pointer: setSample is a C
-- call per sample, several times slower for a load's worth of sound.
-- In a browser (love.js) there is no ffi: a stand-in takes the same
-- integer samples and hands them to setSample, which truncates sample *
-- 32767; the half step away from zero lands it on the same integer.
local function int16(data)
    if hasFfi then
        return ffi.cast("int16_t*", data:getFFIPointer())
    end
    return setmetatable({}, {
        __newindex = function(_, i, v)
            data:setSample(i, (v + (v < 0 and -0.5 or 0.5)) / 32767)
        end,
    })
end

local function write(ptr, from, samples, a, b)
    for i = a, b do
        local s = samples[i]
        s = s > 1 and 1 or (s < -1 and -1 or s)
        ptr[from + i - a] = floor(s * 32767 + 0.5)
    end
end

local function toSoundData(samples, rate)
    local data = love.sound.newSoundData(#samples, rate, 16, 1)
    write(int16(data), 0, samples, 1, #samples)
    return data
end

-- presets: name -> synth parameters.
-- loops (optional): ordered list of { name, song = <song> } or { name,
-- ambience = <params> }, each with an optional volume (default 1); they
-- render in this order.
function sfx.load(presets, loops)
    if not (love.audio and love.sound) then
        return
    end
    local rate = config.audio.sampleRate
    for name, params in pairs(presets) do
        sfx.sources[name] =
            love.audio.newSource(toSoundData(Synth.render(params, rate), rate), "static")
    end
    for _, spec in ipairs(loops or {}) do
        local renderer = spec.song and Music.renderer(spec.song, rate)
            or Music.ambienceRenderer(spec.ambience, rate)
        -- gain: 0..1 under the loop's volume; target and speed drive fades.
        sfx.loops[spec.name] =
            { volume = spec.volume or 1, wanted = false, gain = 0, target = 0, speed = 0 }
        local data = love.sound.newSoundData(renderer.total, rate, 16, 1)
        sfx.pending[#sfx.pending + 1] =
            { name = spec.name, renderer = renderer, data = data, ptr = int16(data) }
    end
    sfx.setVolume(config.audio.levels[config.audio.defaultLevel])
    -- The effects' sample tables are garbage now (megabytes): collect them
    -- here rather than in steps during the first frames of play.
    collectgarbage("collect")
end

local function applyGain(loop)
    if loop.source then
        loop.source:setVolume(loop.volume * loop.gain)
    end
end

local function finish(job)
    local loop = sfx.loops[job.name]
    local src = love.audio.newSource(job.data, "static")
    src:setLooping(true)
    loop.source = src
    applyGain(loop)
    if loop.wanted then
        src:play()
    end
end

-- Renders one chunk of a job and copies it into its SoundData. Returns
-- true when the job is complete.
local function advance(job, chunk)
    local r = job.renderer
    local from = r.pos
    local done = r:run(chunk)
    if r.pos > from then
        write(job.ptr, from, r.samples, from + 1, r.pos)
    end
    if done then
        -- An ambience crossfades its tail into its first half second when
        -- it finishes, after those samples were copied: copy them again.
        write(job.ptr, 0, r.samples, 1, math.min(from, config.audio.sampleRate))
    end
    return done
end

local function render()
    local job = sfx.pending[1]
    if not job then
        return
    end
    local a = config.audio
    local deadline = love.timer.getTime() + a.renderMsPerFrame / 1000
    while job and love.timer.getTime() < deadline do
        if advance(job, a.renderChunk) then
            table.remove(sfx.pending, 1)
            finish(job)
            job = sfx.pending[1]
        end
    end
end

local lastTime

-- Moves every fading loop towards its target; a loop faded out stops.
local function fades()
    local now = love.timer.getTime()
    local dt = lastTime and math.min(0.1, now - lastTime) or 0
    lastTime = now
    for _, loop in pairs(sfx.loops) do
        if loop.gain ~= loop.target then
            local step = loop.speed * dt
            if loop.gain < loop.target then
                loop.gain = math.min(loop.target, loop.gain + step)
            else
                loop.gain = math.max(loop.target, loop.gain - step)
            end
            applyGain(loop)
            if loop.gain == 0 and not loop.wanted and loop.source then
                loop.source:stop()
            end
        end
    end
end

-- Renders pending loops for at most config.audio.renderMsPerFrame and
-- moves the fades along. Play mode only.
function sfx.update()
    render()
    fades()
end

-- Pauses every playing source (the handheld's sleep: a running stream
-- makes odd noises after the wake) and resumes exactly those.
local suspended

function sfx.suspend()
    if love and love.audio and not suspended then
        suspended = love.audio.pause()
    end
end

function sfx.resume()
    if suspended then
        love.audio.play(suspended)
        suspended = nil
    end
end

function sfx.setVolume(v)
    if love and love.audio then
        love.audio.setVolume(v)
    end
end

function sfx.play(name)
    local src = sfx.sources[name]
    if src then
        src:stop()
        src:play()
    end
end

-- Starts (from the beginning) or stops a loop; with `fade` (s) it fades in
-- or out over that time instead of switching at once.
function sfx.loop(name, on, fade)
    local loop = sfx.loops[name]
    if not loop or loop.wanted == on then
        return
    end
    loop.wanted, loop.target = on, on and 1 or 0
    if fade and fade > 0 then
        loop.speed = 1 / fade
    else
        loop.gain, loop.speed = loop.target, 0
    end
    if on then
        if loop.source then
            loop.source:stop()
            loop.source:play()
        end
    elseif loop.source and loop.gain == 0 then
        loop.source:stop()
    end
    applyGain(loop)
end

return sfx
