-- Under the canopy: the fox stops whenever a thorn pod ahead starts to
-- wobble, lets it drop and shatter, then runs on. No hits.
local dsl = require("src.core.sim_dsl")
local bots = require("tests.sim.lib.bots")

local T = 8

local dropped = {}

return dsl.scenario({
    opts = { level = "test", checkpoint = 7 },
    frames = 900,
    bot = bots.waitPods(function(s)
        return s.x >= 216 * T
    end),
    check = function(s)
        for i, p in ipairs(s.pods) do
            dropped[i] = dropped[i] or p.state == "drop"
        end
        return bots.noHits(s)
    end,
    expect = function(s)
        local n = 0
        for i = 1, #s.pods do
            n = n + (dropped[i] and 1 or 0)
        end
        return s.x >= 216 * T and n == #s.pods, ("at x %d, %d pods dropped"):format(s.x, n)
    end,
})
