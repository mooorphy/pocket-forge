-- Walking upright into the low shade costs a heart: it is a real threat
-- that only ducking avoids (see goal_fox).
local dsl = require("src.core.sim_dsl")
local bots = require("tests.sim.lib.bots")

return dsl.scenario({
    opts = { level = "test", checkpoint = 4 },
    frames = 200,
    bot = bots.walkUntilHit(1),
    expect = function(s)
        return s.hearts == 2, ("hearts %d"):format(s.hearts)
    end,
})
