-- Seeded RNG: bit-exact mulberry32, the same sequence as the JavaScript
-- original. Gameplay randomness comes only from here, seeded explicitly.
local bit = require("bit")
local band, bor, bxor, rshift, lshift, tobit =
    bit.band, bit.bor, bit.bxor, bit.rshift, bit.lshift, bit.tobit

-- 32-bit integer multiply (Math.imul); a plain double product would lose bits.
local function imul(a, b)
    local ah, al = rshift(a, 16), band(a, 0xffff)
    local bh, bl = rshift(b, 16), band(b, 0xffff)
    return tobit(al * bl + lshift(tobit(ah * bl + al * bh), 16))
end

local rng = {}

-- Returns a function that yields floats in [0, 1).
function rng.mulberry32(seed)
    seed = tobit(seed)
    return function()
        seed = tobit(seed + 0x6D2B79F5)
        local t = imul(bxor(seed, rshift(seed, 15)), bor(1, seed))
        t = bxor(tobit(t + imul(bxor(t, rshift(t, 7)), bor(61, t))), t)
        local u = bxor(t, rshift(t, 14))
        if u < 0 then
            u = u + 4294967296
        end
        return u / 4294967296
    end
end

return rng
