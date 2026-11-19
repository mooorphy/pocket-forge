-- The wide pit is too wide for a jump; jump plus an air dash at the apex
-- clears it.
local dsl = require("src.core.sim_dsl")
local bots = require("tests.sim.lib.bots")

local FAR_SIDE = 45 * 8

return dsl.scenario({
    opts = { creature = "fox", checkpoint = 1 },
    frames = 240,
    bot = bots.cross({
        creature = "fox",
        edgeTx = 35,
        ability = "dash",
        stop = function(s)
            return s.x >= FAR_SIDE + 4
        end,
    }),
    check = bots.noHits,
    expect = function(s)
        return s.x >= FAR_SIDE and s.y == 121, ("ended at %d,%d"):format(s.x, s.y)
    end,
})
