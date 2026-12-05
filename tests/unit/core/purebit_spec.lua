-- src/core/purebit.lua stands in for LuaJIT's `bit` in the browser
-- (love.js). The tests run on LuaJIT, so every result is checked against
-- the real library.
local native = require("bit")
local purebit = require("src.core.purebit")

local EDGES = {
    0,
    1,
    -1,
    2,
    7,
    31,
    32,
    33,
    255,
    256,
    65535,
    65536,
    0x6D2B79F5,
    0x7FFFFFFF,
    0x80000000,
    -0x80000000,
    0xFFFFFFFF,
    0x100000000,
    -0x100000001,
    2 ^ 40 + 12345,
    -(2 ^ 40) - 7,
    0.5,
    1.5,
    2.5,
    -0.5,
    -1.5,
    3.49,
    -3.51,
    123456.5,
}

-- A seeded sweep on top of the edges: integers and fractions across the
-- 32-bit range and a little beyond it.
local function values()
    local list = {}
    for _, v in ipairs(EDGES) do
        list[#list + 1] = v
    end
    local s = 12345
    for i = 1, 300 do
        s = (s * 1103515245 + 12345) % 2147483648
        local v = s - 1073741824
        if i % 3 == 0 then
            v = v * 4 + 0.5
        elseif i % 3 == 1 then
            v = v / 1000
        end
        list[#list + 1] = v
    end
    return list
end

local VALUES = values()
local SHIFTS = { 0, 1, 4, 7, 8, 15, 16, 24, 31, 32, 33, 40, -1, -8 }

local function same(name, expected, got, ...)
    local args = table.concat({ ... }, ", ")
    assert(
        expected == got,
        ("%s(%s): LuaJIT %s, purebit %s"):format(name, args, tostring(expected), tostring(got))
    )
end

describe("purebit", function()
    it("matches tobit, bnot and bswap", function()
        for _, x in ipairs(VALUES) do
            for _, name in ipairs({ "tobit", "bnot", "bswap" }) do
                same(name, native[name](x), purebit[name](x), x)
            end
        end
    end)

    it("matches band, bor and bxor with two and more operands", function()
        for i, a in ipairs(VALUES) do
            local b = VALUES[(i * 7) % #VALUES + 1]
            local c = VALUES[(i * 13) % #VALUES + 1]
            for _, name in ipairs({ "band", "bor", "bxor" }) do
                same(name, native[name](a, b), purebit[name](a, b), a, b)
                same(name, native[name](a, b, c), purebit[name](a, b, c), a, b, c)
                same(name, native[name](a), purebit[name](a), a)
            end
        end
    end)

    it("matches the shifts and rotations", function()
        for _, x in ipairs(VALUES) do
            for _, n in ipairs(SHIFTS) do
                for _, name in ipairs({ "lshift", "rshift", "arshift", "rol", "ror" }) do
                    same(name, native[name](x, n), purebit[name](x, n), x, n)
                end
            end
        end
    end)

    it("matches tohex with and without a digit count", function()
        for _, x in ipairs(VALUES) do
            same("tohex", native.tohex(x), purebit.tohex(x), x)
            for _, n in ipairs({ 0, 1, 2, 4, 8, 9, 16, 20, -2, -8, -9, -16 }) do
                same("tohex", native.tohex(x, n), purebit.tohex(x, n), x, n)
            end
        end
    end)

    it("keeps the seeded RNG identical", function()
        package.loaded["src.core.rng"] = nil
        local nativeRng = require("src.core.rng")
        package.loaded["src.core.rng"] = nil
        package.loaded.bit = purebit
        local ok, pureRng = pcall(require, "src.core.rng")
        package.loaded.bit = native
        package.loaded["src.core.rng"] = nil
        assert(ok, pureRng)
        assert.are_not.equal(nativeRng, pureRng)
        for _, seed in ipairs({ 1, 42, 0x6D2B79F5, -7 }) do
            local a, b = nativeRng.mulberry32(seed), pureRng.mulberry32(seed)
            for _ = 1, 500 do
                assert.are.equal(a(), b())
            end
        end
    end)
end)
