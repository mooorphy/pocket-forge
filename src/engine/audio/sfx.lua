-- Sound effects and looping tracks. Effects (src/core/synth.lua presets)
-- are rendered at load. Loops (src/core/music.lua songs and ambience beds)
-- are rendered in the background: play mode calls sfx.update() every frame,
-- which renders pending loops within config.audio.renderMsPerFrame, so the
-- first frame does not wait for the music. A loop switched on before it is
-- ready starts when it is. Every call is a no-op while nothing is loaded,
-- so game code may call sfx in headless modes too.
local config = require("src.config")
local Music = require("src.core.music")
local Synth = require("src.core.synth")

local sfx = { sources = {}, loops = {}, pending = {} }

local function toSoundData(samples, rate)
    local data = love.sound.newSoundData(#samples, rate, 16, 1)
    for i, s in ipairs(samples) do
        data:setSample(i - 1, s)
    end
    return data
end

-- presets: name -> synth parameters.
-- loops (optional): name -> { song = <song> } or { ambience = <params> },
-- each with an optional volume (default 1).
function sfx.load(presets, loops)
    if not (love.audio and love.sound) then
        return
    end
    local rate = config.audio.sampleRate
    for name, params in pairs(presets) do
        sfx.sources[name] =
            love.audio.newSource(toSoundData(Synth.render(params, rate), rate), "static")
    end
    local names = {}
    for name in pairs(loops or {}) do
        names[#names + 1] = name
    end
    table.sort(names)
    for _, name in ipairs(names) do
        local spec = loops[name]
        local renderer = spec.song and Music.renderer(spec.song, rate)
            or Music.ambienceRenderer(spec.ambience, rate)
        sfx.loops[name] = { volume = spec.volume or 1, wanted = false }
        sfx.pending[#sfx.pending + 1] = {
            name = name,
            renderer = renderer,
            data = love.sound.newSoundData(renderer.total, rate, 16, 1),
        }
    end
    sfx.setVolume(config.audio.levels[config.audio.defaultLevel])
end

local function finish(job)
    local loop = sfx.loops[job.name]
    local src = love.audio.newSource(job.data, "static")
    src:setLooping(true)
    src:setVolume(loop.volume)
    loop.source = src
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
    local samples, data = r.samples, job.data
    for i = from, r.pos - 1 do
        data:setSample(i, samples[i + 1])
    end
    return done
end

-- Renders pending loops for at most config.audio.renderMsPerFrame.
function sfx.update()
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

function sfx.setVolume(v)
    if love.audio then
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

-- Starts (from the beginning) or stops a loop.
function sfx.loop(name, on)
    local loop = sfx.loops[name]
    if not loop or loop.wanted == on then
        return
    end
    loop.wanted = on
    if loop.source then
        if on then
            loop.source:play()
        else
            loop.source:stop()
        end
    end
end

return sfx
