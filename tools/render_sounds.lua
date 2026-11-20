-- Writes every sound preset (src/game/sounds.lua) and every music loop and
-- ambience bed (src/game/songs.lua) of the game as a WAV file to
-- out/sounds/ for listening, with the render time of each loop (the device
-- is about 10x slower). Run from the repo root: `make sounds`.
package.path = "./?.lua;./?/init.lua;" .. package.path

local config = require("src.config")
local Synth = require("src.core.synth")
local Music = require("src.core.music")
local Wav = require("src.core.wav")
local sounds = require("src.game.sounds")
local songs = require("src.game.songs")

local rate = config.audio.sampleRate
local dir = "out/sounds"
os.execute("mkdir -p " .. dir)

local function write(name, samples)
    local path = ("%s/%s.wav"):format(dir, name)
    local f = assert(io.open(path, "wb"))
    f:write(Wav.encode(samples, rate))
    f:close()
    return path
end

local names = {}
for name in pairs(sounds.presets) do
    names[#names + 1] = name
end
table.sort(names)
for _, name in ipairs(names) do
    local samples = Synth.render(sounds.presets[name], rate)
    print(("%-12s %6.2f s  %s"):format(name, #samples / rate, write(name, samples)))
end

for _, loop in ipairs(songs) do
    local t = os.clock()
    local samples = loop.song and Music.render(loop.song, rate)
        or Music.ambience(loop.ambience, rate)
    local ms = (os.clock() - t) * 1000
    for i, s in ipairs(samples) do
        samples[i] = s * (loop.volume or 1)
    end
    local path = write("loop_" .. loop.name, samples)
    print(("%-12s %6.2f s  %s  (rendered in %.0f ms)"):format(loop.name, #samples / rate, path, ms))
end
