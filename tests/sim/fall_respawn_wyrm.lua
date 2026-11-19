-- Without gliding the wide pit is a fall: one heart, back at lantern 1.
local dsl = require("src.core.sim_dsl")
local bots = require("tests.sim.lib.bots")

return dsl.scenario({
    opts = { creature = "wyrm", checkpoint = 1 },
    frames = 300,
    bot = bots.cross({
        creature = "wyrm",
        edgeTx = 35,
        stop = function(s)
            return s.hearts < 3
        end,
    }),
    expect = function(s)
        local ok = s.hearts == 2 and s.checkpoint == 1 and s.x == 168 and s.y == 116
        return ok, ("hearts %d, checkpoint %d, at %d,%d"):format(s.hearts, s.checkpoint, s.x, s.y)
    end,
})
