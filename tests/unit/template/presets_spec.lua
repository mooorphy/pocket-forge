-- The palette presets /new-game offers (presets/palettes/): each defines
-- exactly the roles in presets/roles.lua, its ramps run dark to light, its
-- window text is readable, and the skeleton's palette is the night preset.
local roles = require("presets.roles")

local DIR = "presets/palettes"
local SKELETON_PALETTE = ".claude/skills/new-game/skeleton/src/game/palette.lua"

local function read(path)
    local f = assert(io.open(path, "rb"))
    local text = f:read("*a")
    f:close()
    return text
end

local function presetNames()
    local list, names = assert(io.popen(("ls %s/*.lua"):format(DIR))), {}
    for path in list:lines() do
        names[#names + 1] = path:match("([%w_]+)%.lua$")
    end
    list:close()
    table.sort(names)
    return names
end

-- WCAG relative luminance of an { r, g, b } in 0..1.
local function luminance(c)
    local function lin(v)
        return v <= 0.03928 and v / 12.92 or ((v + 0.055) / 1.055) ^ 2.4
    end
    return 0.2126 * lin(c[1]) + 0.7152 * lin(c[2]) + 0.0722 * lin(c[3])
end

local function contrast(a, b)
    local la, lb = luminance(a), luminance(b)
    return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05)
end

local function expectedNames()
    local names = {}
    for _, c in ipairs(roles.colors) do
        names[c] = true
    end
    for _, r in ipairs(roles.ramps) do
        for i = 1, r[2] do
            names[r[1]:lower() .. i] = true
        end
    end
    return names
end

describe("palette presets", function()
    local names = presetNames()

    it("are the four the grill offers", function()
        assert.same({ "dusk", "ember", "meadow", "night" }, names)
    end)

    for _, name in ipairs(names) do
        describe(name, function()
            local P = assert(loadfile(("%s/%s.lua"):format(DIR, name)))()

            it("is named after its file", function()
                assert.equal(name, P.name)
            end)

            it("defines exactly the roles", function()
                local want = expectedNames()
                for colour in pairs(P.hex) do
                    assert.is_true(want[colour] == true, "extra colour " .. colour)
                end
                for colour in pairs(want) do
                    assert.is_truthy(P.hex[colour], "missing colour " .. colour)
                end
                for key, value in pairs(roles.ui) do
                    assert.is_truthy(P.ui[key], "missing ui role " .. key)
                    if type(P.ui[key][1]) ~= "table" then
                        assert.same(P[value], P.ui[key])
                    end
                end
            end)

            it("runs every ramp dark to light", function()
                for _, r in ipairs(roles.ramps) do
                    local ramp = P[r[1]]
                    assert.equal(r[2], #ramp, r[1])
                    for i = 2, #ramp do
                        assert.is_true(
                            luminance(ramp[i]) > luminance(ramp[i - 1]),
                            ("%s: step %d is not lighter than step %d"):format(r[1], i, i - 1)
                        )
                    end
                end
            end)

            it("keeps window text readable", function()
                for i, fill in ipairs(P.PANEL) do
                    assert.is_true(contrast(P.text, fill) >= 4.5, "text on panel" .. i)
                end
                assert.is_true(contrast(P.dim, P.panel1) >= 3, "dim on panel1")
                assert.is_true(contrast(P.light3, P.panel1) >= 3, "accent on panel1")
            end)
        end)
    end

    it("gives the skeleton the night preset", function()
        assert.equal(read(DIR .. "/night.lua"), read(SKELETON_PALETTE))
    end)
end)
