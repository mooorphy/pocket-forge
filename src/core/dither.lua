-- Pixel-art helpers without LÖVE, for generated art: a 4x4 Bayer dither
-- and a stable position hash. Visual variety only, never gameplay.
local bit = require("bit")

local band = bit.band
local floor = math.floor

local dither = {}

local THRESHOLD = {}
for i, v in ipairs({ 0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5 }) do
    THRESHOLD[i] = (v + 0.5) / 16
end

-- True when coverage v (0..1) lights pixel x, y in a 4x4 Bayer pattern.
-- x, y must be integers.
function dither.on(x, y, v)
    return v > THRESHOLD[band(y, 3) * 4 + band(x, 3) + 1]
end

-- Stable pseudo-random value in [0, 1) per position.
function dither.hash(x, y)
    local s = math.sin(x * 127.1 + y * 311.7) * 43758.5453
    return s - floor(s)
end

return dither
