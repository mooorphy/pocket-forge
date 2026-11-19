-- Without the dash the wide pit is a fall: one heart, back at lantern 1.
local dsl = require("src.core.sim_dsl")
local bots = require("tests.sim.lib.bots")

return dsl.scenario({
    opts = { creature = "fox", checkpoint = 1 },
    frames = 300,
    bot = bots.cross({
        creature = "fox",
        edgeTx = 35,
        stop = function(s)
            return s.hearts < 3
        end,
    }),
    expect = function(s)
        local ok = s.hearts == 2 and s.checkpoint == 1 and s.x == 168 and s.y == 121
        return ok, ("hearts %d, checkpoint %d, at %d,%d"):format(s.hearts, s.checkpoint, s.x, s.y)
    end,
})
