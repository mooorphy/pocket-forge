-- The run jump from gallery B's end without the dash falls short of the
-- cache ledge and lands safely on the main path below. The two motes on
-- the run-up are taken, none of the cache.
local dsl = require("src.core.sim_dsl")
local bots = require("tests.sim.lib.bots")

local T = 8

return dsl.scenario({
    opts = { level = "roots", at = 317, row = 20 },
    frames = 150,
    bot = bots.route({
        jumps = { { 321 } },
        stop = function(s)
            return s.y + s.h == 38 * T
        end,
    }),
    check = bots.noHits,
    expect = function(s)
        return s.motes == 2 and s.x > 321 * T and s.y + s.h == 38 * T,
            ("motes %d at %d,%d"):format(s.motes, s.x, s.y)
    end,
})
