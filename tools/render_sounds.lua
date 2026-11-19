-- Writes every sound preset of the game (src/game/sounds.lua) as a WAV file
-- to out/sounds/ for listening. Run from the repo root: `make sounds`.
package.path = "./?.lua;./?/init.lua;" .. package.path

local config = require("src.config")
local Synth = require("src.core.synth")
local Wav = require("src.core.wav")
local presets = require("src.game.sounds")

local rate = config.audio.sampleRate
local dir = "out/sounds"
os.execute("mkdir -p " .. dir)

local names = {}
for name in pairs(presets) do
    names[#names + 1] = name
end
table.sort(names)
for _, name in ipairs(names) do
    local samples = Synth.render(presets[name], rate)
    local path = ("%s/%s.wav"):format(dir, name)
    local f = assert(io.open(path, "wb"))
    f:write(Wav.encode(samples, rate))
    f:close()
    print(("%-12s %6.2f s  %s"):format(name, #samples / rate, path))
end
