-- Whole-number scaling on every target handheld's screen (src/config.lua
-- config.screens): the canvas fits, is as large as it can be and sits in
-- the middle.
local config = require("src.config")
local screen = require("src.engine.render.screen")

describe("screen layout", function()
    it("picks the expected scale and borders on the target screens", function()
        local want = {
            ["640x480"] = { 3, 0, 0 },
            ["720x480"] = { 3, 40, 0 },
            ["720x720"] = { 3, 40, 120 },
            ["960x544"] = { 3, 160, 32 },
            ["480x320"] = { 2, 27, 0 },
        }
        for _, name in ipairs(config.screens) do
            local w, h = name:match("^(%d+)x(%d+)$")
            assert.same(want[name], { screen.layout(tonumber(w), tonumber(h)) }, name)
        end
    end)

    it("fits the largest whole scale on any screen", function()
        for _, size in ipairs({ { 213, 160 }, { 1024, 768 }, { 1280, 720 }, { 300, 200 } }) do
            local w, h = size[1], size[2]
            local s, x, y = screen.layout(w, h)
            assert.is_true(config.VW * s <= w and config.VH * s <= h)
            assert.is_false(config.VW * (s + 1) <= w and config.VH * (s + 1) <= h)
            assert.equal(math.floor((w - config.VW * s) / 2), x)
            assert.equal(math.floor((h - config.VH * s) / 2), y)
        end
    end)

    it("never scales below 1", function()
        assert.equal(1, (screen.layout(100, 80)))
    end)
end)
