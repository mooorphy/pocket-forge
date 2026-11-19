-- An air dash through the flutter-shade defeats it without a hit.
local dsl = require("src.core.sim_dsl")
local bots = require("tests.sim.lib.bots")

return dsl.scenario({
    opts = { creature = "fox", checkpoint = 3 },
    frames = 240,
    bot = bots.dashThrough("fox", -1, 30),
    check = bots.noHits,
    expect = function(s)
        return s.defeated == 1, ("defeated %d"):format(s.defeated)
    end,
})
