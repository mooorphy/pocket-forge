local InputState = require("src.core.input_state")
local World = require("src.game.world")
local config = require("src.game.config")
local engineConfig = require("src.config")

local NAMES = { "left", "right", "up", "down", "confirm" }

local function stepWith(world, input, raw, n)
    for _ = 1, n do
        input:update(raw)
        world:step(input)
    end
end

describe("world", function()
    it("leaves the title on A with a sound", function()
        local w, input = World.new({}), InputState.new(NAMES)
        stepWith(w, input, {}, 5)
        assert.equal("title", w.scene)
        stepWith(w, input, { confirm = true }, 1)
        assert.equal("play", w.scene)
        assert.equal("start", w.sound)
    end)

    it("moves at the configured speed", function()
        local w, input = World.new({ scene = "play" }), InputState.new(NAMES)
        local x0 = w.x
        stepWith(w, input, { right = true }, engineConfig.FPS)
        assert.is_near(x0 + config.player.speed, w.x, 1e-6)
    end)

    it("stays inside the screen", function()
        local w, input = World.new({ scene = "play" }), InputState.new(NAMES)
        stepWith(w, input, { right = true, up = true }, 600)
        assert.equal(engineConfig.VW - config.player.size, w.x)
        assert.equal(config.player.top, w.y)
    end)
end)
