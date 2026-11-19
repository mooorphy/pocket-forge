-- Level 1's dash cache: from the stump a jump plus dash reaches the high
-- ledge and its 4 motes.
local dsl = require("src.core.sim_dsl")
local bots = require("tests.sim.lib.bots")

return dsl.scenario({
    opts = { level = "edge", at = 119 },
    frames = 180,
    bot = bots.route({
        jumps = { { 122, dash = true } },
        stop = function(s)
            return s.motes >= 4
        end,
    }),
    check = bots.noHits,
    expect = function(s)
        return s.motes == 4, ("motes %d"):format(s.motes)
    end,
})
