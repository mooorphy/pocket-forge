-- Renders the game's sound presets (src/core/synth.lua parameter tables)
-- once and plays cached sources. Every call is a no-op while nothing is
-- loaded, so game code may call sfx.play in headless modes too.
local config = require("src.config")
local Synth = require("src.core.synth")

local sfx = { sources = {} }

local function toSoundData(samples, rate)
    local data = love.sound.newSoundData(#samples, rate, 16, 1)
    for i, s in ipairs(samples) do
        data:setSample(i - 1, s)
    end
    return data
end

-- presets: name -> synth parameters.
function sfx.load(presets)
    if not (love.audio and love.sound) then
        return
    end
    local rate = config.audio.sampleRate
    for name, params in pairs(presets) do
        sfx.sources[name] =
            love.audio.newSource(toSoundData(Synth.render(params, rate), rate), "static")
    end
    sfx.setVolume(config.audio.volume)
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

return sfx
