local Timestep = require("src.core.timestep")
local InputState = require("src.core.input_state")
local Buttons = require("src.core.buttons")
local Palette = require("src.core.palette")
local rng = require("src.core.rng")
local dither = require("src.core.dither")

describe("timestep", function()
    it("runs whole steps and keeps the remainder", function()
        local ts = Timestep.new(60, 5)
        local steps = ts:advance(2.5 / 60, function() end)
        assert.are.equal(2, steps)
        assert.is_true(math.abs(ts.acc - 0.5 / 60) < 1e-9)
    end)

    it("caps catch-up steps after a hitch", function()
        local ts = Timestep.new(60, 5)
        assert.are.equal(5, ts:advance(1, function() end))
    end)

    it("runs one step per jittery 60 Hz frame and one per two 120 Hz frames", function()
        local ts = Timestep.new(60, 5)
        for i = 1, 200 do
            local jitter = (i % 3 - 1) * 0.0008
            assert.are.equal(1, ts:advance(1 / 60 + jitter, function() end))
        end
        local fast, total = Timestep.new(60, 5), 0
        for i = 1, 200 do
            total = total
                + fast:advance(1 / 120 + (i % 2 == 0 and 0.0004 or -0.0004), function() end)
            assert.are.equal(math.floor(i / 2), total)
        end
    end)

    it("leaves frame times far from a step alone", function()
        local ts = Timestep.new(60, 5, 0.001)
        ts:advance(0.010, function() end)
        assert.is_true(math.abs(ts.acc - 0.010) < 1e-9)
    end)
end)

describe("input state", function()
    it("reports pressed and released for one frame only", function()
        local s = InputState.new({ "jump", "left" })
        s:update({ jump = true })
        assert.is_true(s:pressed("jump"))
        s:update({ jump = true })
        assert.is_false(s:pressed("jump"))
        assert.is_true(s:down("jump"))
        s:update({})
        assert.is_true(s:released("jump"))
        assert.is_false(s:any())
    end)

    it("ignores names the game did not declare", function()
        local s = InputState.new({ "left" })
        s:update({ left = true, other = true })
        assert.is_true(s:down("left"))
        assert.is_nil(s:down("other"))
    end)
end)

describe("rng", function()
    it("matches mulberry32 bit for bit", function()
        local r = rng.mulberry32(7)
        assert.are.equal(0.011704753153026104, r())
        assert.are.equal(0.06195825757458806, r())
        assert.are.equal(0.97690763277933, r())
        assert.are.equal(0.2604658124037087, rng.mulberry32(99)())
    end)
end)

describe("dither", function()
    it("lights none at 0, all at 1 and half of a 4x4 block at 0.5", function()
        local lit = { [0] = 0, [0.5] = 0, [1] = 0 }
        for v in pairs(lit) do
            for y = 0, 3 do
                for x = 0, 3 do
                    lit[v] = lit[v] + (dither.on(x, y, v) and 1 or 0)
                end
            end
        end
        assert.are.same({ [0] = 0, [0.5] = 8, [1] = 16 }, lit)
    end)

    it("hashes positions into [0, 1), the same every time", function()
        local h = dither.hash(12, 34)
        assert.is_true(h >= 0 and h < 1)
        assert.are.equal(h, dither.hash(12, 34))
        assert.are_not.equal(h, dither.hash(13, 34))
    end)
end)

describe("buttons", function()
    it("derives keys and pad buttons from the action list", function()
        local b = Buttons.bind({ { "jump", "a" }, { "confirm", "a", "start" } })
        assert.are.same({ "jump", "confirm" }, b.names)
        assert.are.same({ "x", "space" }, b.keys.jump)
        assert.are.same({ "x", "space", "return", "escape" }, b.keys.confirm)
        assert.are.same({ "a", "start" }, b.pads.confirm)
    end)

    it("uses the gptokeyb mapping as the first key of every button", function()
        local gptk = {
            a = "x",
            b = "z",
            x = "v",
            y = "c",
            start = "return",
            select = "rshift",
            up = "up",
            down = "down",
            left = "left",
            right = "right",
        }
        for _, button in ipairs(Buttons.LIST) do
            assert.are.equal(gptk[button], Buttons.KEYS[button][1], button)
            assert.is_string(Buttons.PAD[button], button)
        end
    end)

    it("rejects unknown buttons", function()
        assert.has_error(function()
            Buttons.bind({ { "jump", "l1" } })
        end)
    end)
end)

describe("palette", function()
    local function preset()
        return {
            name = "Test",
            colors = { dark = "#000000", mid = "#808080", light = "#FFFFFF", red = "#FF0000" },
            ramps = { GREY = { "dark", "mid", "light" } },
            ui = {
                frame = "GREY",
                fill = "GREY",
                text = "light",
                dim = "mid",
                accent = "red",
                ink = "dark",
            },
        }
    end
    local P = Palette.build(preset())

    it("converts hex to RGB floats", function()
        assert.are.same({ 1, 0, 0 }, P.red)
        assert.are.equal(128 / 255, P.mid[1])
        assert.are.equal("Test", P.name)
    end)

    it("resolves the UI roles to colours and ramps", function()
        assert.are.equal(P.GREY, P.ui.frame)
        assert.are.equal(P.red, P.ui.accent)
        assert.are.equal(P.dark, P.ui.ink)
    end)

    it("lists every problem in a preset", function()
        local p = preset()
        p.colors.shift = "#000000"
        p.colors.blue = "blue"
        p.ramps.SHORT = { "dark", "nope" }
        p.ui.fill = "SHORT"
        p.ui.dim = "GREY"
        p.ui.ink = nil
        local ok, err = pcall(Palette.build, p)
        assert.is_false(ok)
        assert.matches('colour "shift": reserved name', err, 1, true)
        assert.matches('colour "blue": "blue" is not #RRGGBB', err, 1, true)
        assert.matches('ramp SHORT: unknown colour "nope"', err, 1, true)
        assert.matches("ui.fill: must name a ramp with at least 3 colours", err, 1, true)
        assert.matches("ui.dim: must name a colour", err, 1, true)
        assert.matches("ui.ink: must name a colour", err, 1, true)
    end)

    it("shifts along a ramp and clamps at its ends", function()
        assert.are.equal(P.light, P.shift(P.mid, 1))
        assert.are.equal(P.dark, P.shift(P.mid, -5))
        assert.are.equal(P.red, P.shift(P.red, 1))
    end)

    it("rejects malformed colours", function()
        assert.has_error(function()
            Palette.rgb("red")
        end)
    end)
end)
