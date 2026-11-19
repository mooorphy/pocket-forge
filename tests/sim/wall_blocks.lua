-- Walking and dashing into the pillar stops the sprite flush at its left edge.
local dsl = require("src.core.sim_dsl")
local config = require("src.game.config")

local wall = config.walls[1]
local edge = wall.x - config.player.size

return dsl.scenario({
    opts = { start = { x = 60, y = 60 }, motes = { { 20, 140 }, { 30, 140 }, { 40, 140 } } },
    frames = 120,
    input = function(t)
        t.hold("right", 0, 119)
        t.press("dash", 10)
        t.press("dash", 80)
    end,
    check = function(s)
        if s.x > edge then
            return false, ("x %.2f went past the wall edge %d"):format(s.x, edge)
        end
    end,
    expect = function(s)
        if s.x ~= edge then
            return false, ("x %.2f, expected flush at %d"):format(s.x, edge)
        end
        return true
    end,
})
