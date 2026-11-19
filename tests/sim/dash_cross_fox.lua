-- The wide pit is too wide for a jump; jump plus an air dash at the apex
-- clears it.
local dsl = require("src.core.sim_dsl")
local bots = require("tests.sim.lib.bots")

local FAR_SIDE = 45 * 8

return dsl.scenario({
    opts = { level = "test", checkpoint = 1 },
    frames = 240,
    bot = bots.cross({
        edgeTx = 35,
        dash = true,
        stop = function(s)
            return s.x >= FAR_SIDE + 4
        end,
    }),
    check = bots.noHits,
    expect = function(s)
        return s.x >= FAR_SIDE and s.y == 121, ("ended at %d,%d"):format(s.x, s.y)
    end,
})
