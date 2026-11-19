-- The same jump from the stump without the dash falls short of the cache
-- ledge and lands safely on the ground below.
local dsl = require("src.core.sim_dsl")
local bots = require("tests.sim.lib.bots")

return dsl.scenario({
    opts = { level = "edge", at = 119 },
    frames = 120,
    bot = bots.route({ jumps = { { 122 } } }),
    check = bots.noHits,
    expect = function(s)
        return s.motes == 0 and s.x > 136 * 8 and s.y == 120 - 7,
            ("motes %d at %d,%d"):format(s.motes, s.x, s.y)
    end,
})
