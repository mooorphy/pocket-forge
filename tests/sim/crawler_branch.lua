-- A crawler patrolling a branch four rows up: the fox jumps from the floor
-- and stomps it.
local dsl = require("src.core.sim_dsl")
local bots = require("tests.sim.lib.bots")

return dsl.scenario({
    opts = { level = "test", at = 236 },
    frames = 240,
    bot = bots.stomp(1, 48),
    check = bots.noHits,
    expect = function(s)
        return s.defeated == 1, ("defeated %d"):format(s.defeated)
    end,
})
