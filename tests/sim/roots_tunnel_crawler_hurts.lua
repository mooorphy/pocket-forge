-- Walking into the crawler in level 2's one-tile tunnel without the dash
-- costs hearts: the tunnel is too low to jump over it.
local dsl = require("src.core.sim_dsl")
local bots = require("tests.sim.lib.bots")

return dsl.scenario({
    opts = { level = "roots", at = 110, row = 23 },
    frames = 240,
    bot = bots.walkUntilHit(1),
    expect = function(s)
        return s.hearts < 3 and s.defeated == 0,
            ("hearts %d, defeated %d at x %d"):format(s.hearts, s.defeated, s.x)
    end,
})
