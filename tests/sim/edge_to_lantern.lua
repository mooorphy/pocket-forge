-- Level 1 from the start to the lantern: steps, two pits, the stub, the
-- crawler (stomped) and the thorns, without a hit.
local dsl = require("src.core.sim_dsl")
local bots = require("tests.sim.lib.bots")

return dsl.scenario({
    opts = { level = "edge" },
    frames = 900,
    bot = bots.route({
        jumps = { { 18 }, { 26 }, { 34 }, { 49 }, { 76 }, { 91, early = 8 } },
        hop = 30,
        stop = function(s)
            return s.checkpoint >= 1
        end,
    }),
    check = bots.noHits,
    expect = function(s)
        return s.checkpoint == 1, ("checkpoint %d at x %d"):format(s.checkpoint, s.x)
    end,
})
