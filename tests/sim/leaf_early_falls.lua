-- Jumping while the leaf rests at the far side of the pit falls short:
-- a heart, and back to the lantern. The pit needs the leaf.
local dsl = require("src.core.sim_dsl")
local bots = require("tests.sim.lib.bots")
local config = require("src.game.config")

local T = 8

return dsl.scenario({
    opts = { level = "test", checkpoint = 5 },
    frames = 600,
    bot = bots.waitThen(
        112,
        function(s)
            return s.plats[1].x == 127 * T
        end,
        bots.cross({
            edgeTx = 114,
            stop = function(s)
                return s.hearts < config.hearts
            end,
        })
    ),
    expect = function(s)
        local ok = s.hearts == config.hearts - 1 and s.checkpoint == 5 and s.x == 108 * T
        return ok, ("hearts %d, checkpoint %d at x %d"):format(s.hearts, s.checkpoint, s.x)
    end,
})
