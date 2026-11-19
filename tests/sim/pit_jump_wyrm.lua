-- A plain jump over the first pit, on to the first lantern.
local dsl = require("src.core.sim_dsl")
local bots = require("tests.sim.lib.bots")

return dsl.scenario({
    opts = { creature = "wyrm" },
    frames = 240,
    bot = bots.cross({
        creature = "wyrm",
        edgeTx = 15,
        stop = function(s)
            return s.checkpoint >= 1
        end,
    }),
    check = bots.noHits,
    expect = function(s)
        return s.checkpoint == 1, ("checkpoint %d"):format(s.checkpoint)
    end,
})
