-- The run jump from crown B's last island without the dash falls short of
-- the cache ledge and lands safely on trunk 6 below. The mote on the
-- run-up is taken, none of the cache.
local dsl = require("src.core.sim_dsl")
local bots = require("tests.sim.lib.bots")

local T = 8

return dsl.scenario({
    opts = { level = "grove", at = 209, row = 10 },
    frames = 150,
    bot = bots.route({
        jumps = { { 213 } },
        stop = function(s)
            return s.y + s.h == 36 * T
        end,
    }),
    check = bots.noHits,
    expect = function(s)
        return s.motes <= 2 and s.x > 213 * T and s.y + s.h == 36 * T,
            ("motes %d at %d,%d"):format(s.motes, s.x, s.y)
    end,
})
