-- The wide pit is too wide for a jump; jump plus gliding clears it.
local dsl = require("src.core.sim_dsl")
local bots = require("tests.sim.lib.bots")

local FAR_SIDE = 45 * 8

return dsl.scenario({
    opts = { creature = "wyrm", checkpoint = 1 },
    frames = 300,
    bot = bots.cross({
        creature = "wyrm",
        edgeTx = 35,
        ability = "glide",
        stop = function(s)
            return s.x >= FAR_SIDE + 4
        end,
    }),
    check = bots.noHits,
    expect = function(s)
        return s.x >= FAR_SIDE and s.y == 116, ("ended at %d,%d"):format(s.x, s.y)
    end,
})
