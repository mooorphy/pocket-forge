-- Jumping onto the crawler behind the stub defeats it without a hit.
local dsl = require("src.core.sim_dsl")
local bots = require("tests.sim.lib.bots")

return dsl.scenario({
    opts = { creature = "wyrm", checkpoint = 2 },
    frames = 400,
    bot = bots.stomp("wyrm", 1, 40),
    check = bots.noHits,
    expect = function(s)
        return s.defeated == 1, ("defeated %d"):format(s.defeated)
    end,
})
