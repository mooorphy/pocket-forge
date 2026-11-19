-- From lantern 4, ducking and crawling under the low shade in the open, on
-- to lantern 5. Walking upright into it hurts (low_shade_hurts_fox).
local dsl = require("src.core.sim_dsl")
local bots = require("tests.sim.lib.bots")

local crawl = bots.crawlUnder(12)

return dsl.scenario({
    opts = { level = "test", checkpoint = 4 },
    frames = 600,
    bot = function(s, frame, t)
        if s.checkpoint < 5 then
            crawl(s, frame, t)
        end
    end,
    check = bots.noHits,
    expect = function(s)
        return s.checkpoint == 5, ("checkpoint %d"):format(s.checkpoint)
    end,
})
