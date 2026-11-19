-- Human timing at level 1's dash pit: jumping 8 px early and dashing right
-- after the jump still crosses it.
local dsl = require("src.core.sim_dsl")
local bots = require("tests.sim.lib.bots")

local FAR_SIDE = 136 * 8

return dsl.scenario({
    opts = { level = "edge", checkpoint = 1 },
    frames = 240,
    bot = bots.cross({
        edgeTx = 126,
        dash = true,
        early = 8,
        dashAt = 2,
        stop = function(s)
            return s.x >= FAR_SIDE + 4
        end,
    }),
    check = bots.noHits,
    expect = function(s)
        return s.x >= FAR_SIDE and s.hearts == 3, ("ended at x %d, hearts %d"):format(s.x, s.hearts)
    end,
})
