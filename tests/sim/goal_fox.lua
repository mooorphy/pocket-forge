-- From the last lantern, crawling under the low shade, to the great
-- lantern.
local dsl = require("src.core.sim_dsl")
local bots = require("tests.sim.lib.bots")

return dsl.scenario({
    opts = { level = "test", checkpoint = 4 },
    frames = 600,
    bot = bots.crawlUnder(12),
    check = bots.noHits,
    expect = function(s)
        return s.status == "won", "status " .. s.status
    end,
})
