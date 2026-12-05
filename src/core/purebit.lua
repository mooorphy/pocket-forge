-- LuaJIT's BitOp library in pure Lua 5.1, for runtimes without LuaJIT
-- (love.js in a browser). main.lua installs it as `bit` only where
-- require("bit") fails. Results match LuaJIT's: signed 32-bit numbers,
-- and fractions round to nearest even like LuaJIT's number-to-bit
-- conversion, so seeds, the RNG and replays stay identical.
local floor = math.floor

local M32 = 4294967296
local M31 = 2147483648
-- Adding and subtracting 2^52 + 2^51 rounds a double to an integer, half
-- to even, exactly as LuaJIT does before it takes the low 32 bits.
local ROUND = 6755399441055744

-- Byte tables for the two-operand ops, index a * 256 + b.
local AND, OR, XOR = {}, {}, {}
for a = 0, 255 do
    for b = 0, 255 do
        local rAnd, rOr, rXor, p, x, y = 0, 0, 0, 1, a, b
        for _ = 1, 8 do
            local bx, by = x % 2, y % 2
            if bx == 1 and by == 1 then
                rAnd = rAnd + p
            end
            if bx == 1 or by == 1 then
                rOr = rOr + p
            end
            if bx ~= by then
                rXor = rXor + p
            end
            x, y, p = floor(x / 2), floor(y / 2), p * 2
        end
        local k = a * 256 + b
        AND[k], OR[k], XOR[k] = rAnd, rOr, rXor
    end
end

-- Any number to its unsigned 32-bit value.
local function u32(x)
    return ((x + ROUND) - ROUND) % M32
end

local function s32(u)
    if u >= M31 then
        return u - M32
    end
    return u
end

local function op(t, a, b)
    local r, p = 0, 1
    for _ = 1, 4 do
        r = r + t[(a % 256) * 256 + (b % 256)] * p
        a, b, p = floor(a / 256), floor(b / 256), p * 256
    end
    return r
end

local function fold(t, x, ...)
    local r = u32(x)
    for i = 1, select("#", ...) do
        r = op(t, r, u32((select(i, ...))))
    end
    return s32(r)
end

local function shift(n)
    return u32(n) % 32
end

local bit = {}

function bit.tobit(x)
    return s32(u32(x))
end

function bit.bnot(x)
    return s32(M32 - 1 - u32(x))
end

function bit.band(...)
    return fold(AND, ...)
end

function bit.bor(...)
    return fold(OR, ...)
end

function bit.bxor(...)
    return fold(XOR, ...)
end

function bit.lshift(x, n)
    return s32(u32(x) * 2 ^ shift(n) % M32)
end

function bit.rshift(x, n)
    return s32(floor(u32(x) / 2 ^ shift(n)))
end

function bit.arshift(x, n)
    return s32(u32(floor(s32(u32(x)) / 2 ^ shift(n))))
end

function bit.rol(x, n)
    local u, k = u32(x), shift(n)
    return s32((u * 2 ^ k) % M32 + floor(u / 2 ^ (32 - k)))
end

function bit.ror(x, n)
    return bit.rol(x, 32 - shift(n))
end

function bit.bswap(x)
    local u = u32(x)
    local b0, b1, b2, b3 =
        u % 256, floor(u / 256) % 256, floor(u / 65536) % 256, floor(u / 16777216)
    return s32(((b0 * 256 + b1) * 256 + b2) * 256 + b3)
end

function bit.tohex(x, n)
    n = n == nil and 8 or bit.tobit(n)
    local digits = n < 0 and -n or n
    local hex = string.format(n < 0 and "%08X" or "%08x", u32(x))
    if digits > 8 then
        -- LuaJIT pads the zero-extended value with zeros, without a limit.
        return string.rep("0", digits - 8) .. hex
    end
    return hex:sub(9 - digits)
end

return bit
