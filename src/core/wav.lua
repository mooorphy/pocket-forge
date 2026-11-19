-- Encodes float samples in [-1, 1] as a 16-bit mono PCM WAV file string.
local bit = require("bit")

local Wav = {}

local function u32(n)
    return string.char(
        bit.band(n, 0xff),
        bit.band(bit.rshift(n, 8), 0xff),
        bit.band(bit.rshift(n, 16), 0xff),
        bit.band(bit.rshift(n, 24), 0xff)
    )
end

local function u16(n)
    return string.char(bit.band(n, 0xff), bit.band(bit.rshift(n, 8), 0xff))
end

function Wav.encode(samples, rate)
    local n = #samples
    local parts = {
        "RIFF",
        u32(36 + n * 2),
        "WAVEfmt ",
        u32(16),
        u16(1), -- PCM
        u16(1), -- mono
        u32(rate),
        u32(rate * 2),
        u16(2),
        u16(16),
        "data",
        u32(n * 2),
    }
    local chunk = {}
    for i = 1, n do
        local s = math.max(-1, math.min(1, samples[i]))
        local v = math.floor(s * 32767 + 0.5)
        if v < 0 then
            v = v + 65536
        end
        chunk[#chunk + 1] = u16(v)
        if #chunk == 4096 then
            parts[#parts + 1] = table.concat(chunk)
            chunk = {}
        end
    end
    parts[#parts + 1] = table.concat(chunk)
    return table.concat(parts)
end

return Wav
