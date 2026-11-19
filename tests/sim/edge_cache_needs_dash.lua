-- The jump from canopy B's branch end without the dash falls short of the
-- cache ledge and lands safely on the main path below.
local dsl = require("src.core.sim_dsl")
local bots = require("tests.sim.lib.bots")

local T = 8

return dsl.scenario({
    opts = { level = "edge", at = 203 },
    frames = 150,
    bot = bots.route({
        jumps = { { 206 } },
        stop = function(s)
            return s.y + s.h == 33 * T
        end,
    }),
    check = bots.noHits,
    expect = function(s)
        return s.motes == 0 and s.x > 206 * T and s.y + s.h == 33 * T,
            ("motes %d at %d,%d"):format(s.motes, s.x, s.y)
    end,
})
