local Contract = require("src.core.contract")
local InputState = require("src.core.input_state")
local World = require("src.game.world")
local config = require("src.game.config")
local Game = require("src.game")

local function idle()
    local s = InputState.new({ "left", "right", "up", "down", "dash", "restart" })
    s:update({})
    return s
end

describe("stub world", function()
    it("places the same motes for the same seed, other ones for another", function()
        local a, b, c = World.new(5), World.new(5), World.new(6)
        assert.are.same(a.motes, b.motes)
        assert.are_not.same(a.motes, c.motes)
        assert.are.equal(config.motes.count, #a.motes)
    end)

    it("keeps seeded motes inside the field and off the walls", function()
        local f, size = config.field, config.motes.size
        for seed = 1, 50 do
            for _, m in ipairs(World.new(seed).motes) do
                assert.is_true(m.x >= f.x and m.x + size <= f.x + f.w, "seed " .. seed)
                assert.is_true(m.y >= f.y and m.y + size <= f.y + f.h, "seed " .. seed)
                for _, w in ipairs(config.walls) do
                    local hit = m.x < w.x + w.w
                        and w.x < m.x + size
                        and m.y < w.y + w.h
                        and w.y < m.y + size
                    assert.is_false(hit, "seed " .. seed)
                end
            end
        end
    end)

    it("stops changing once the run is over", function()
        local w = World.new(1)
        w.status = "lost"
        w:step(idle(), 1 / 60)
        assert.are.equal(0, w.frame)
    end)
end)

describe("stub game", function()
    it("implements the game contract", function()
        assert.is_true(Contract.check(Game))
        assert.is_true(Contract.checkInstance(Game.new(1, {})))
    end)
end)
