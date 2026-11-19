-- Walking into the thorns costs one heart and knocks the wyrm back.
local dsl = require("src.core.sim_dsl")
local bots = require("tests.sim.lib.bots")

return dsl.scenario({
    opts = { creature = "wyrm", checkpoint = 3 },
    frames = 180,
    bot = bots.walkUntilHit(-1),
    expect = function(s)
        return s.hearts == 2 and s.x > 61 * 8, ("hearts %d at x %d"):format(s.hearts, s.x)
    end,
})
