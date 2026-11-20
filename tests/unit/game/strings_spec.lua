-- Silkscreen covers printable Latin-1 only; busted cannot open the TTF, so
-- every in-game string is checked against that range.
local strings = require("src.game.strings")

-- UTF-8 -> list of code points; nil for malformed text.
local function codepoints(s)
    local list, i = {}, 1
    while i <= #s do
        local c = s:byte(i)
        if c < 0x80 then
            list[#list + 1], i = c, i + 1
        elseif c >= 0xC2 and c <= 0xDF and i < #s then
            list[#list + 1], i = (c - 0xC0) * 64 + (s:byte(i + 1) - 0x80), i + 2
        else
            return nil
        end
    end
    return list
end

local function printable(cp)
    return (cp >= 0x20 and cp <= 0x7E) or (cp >= 0xA0 and cp <= 0xFF)
end

-- Every text in a table of texts and nested tables.
local function each(t, prefix, fn)
    for key, v in pairs(t) do
        local name = prefix .. tostring(key)
        if type(v) == "table" then
            each(v, name .. ".", fn)
        else
            fn(name, v)
        end
    end
end

describe("strings", function()
    it("use only characters the font has", function()
        each(strings, "", function(key, text)
            local cps = codepoints(text)
            assert.is_not_nil(cps, key .. ": not Latin-1 UTF-8")
            for _, cp in ipairs(cps) do
                assert.is_true(printable(cp), ("%s: U+%04X is not in the font"):format(key, cp))
            end
        end)
    end)

    it("name every level", function()
        for _, def in ipairs(require("src.game.levels").list) do
            assert.is_string(strings.levels[def.id], def.id)
        end
    end)
end)
