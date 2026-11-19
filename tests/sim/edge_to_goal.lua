-- Level 1 from the lantern to the great lantern: the dash pit, over the
-- stump, ducking under the low shade, thorns and crawlers, the pit, the
-- branch bridge and the last dash pit, without a hit.
local dsl = require("src.core.sim_dsl")
local bots = require("tests.sim.lib.bots")

return dsl.scenario({
    opts = { level = "edge", checkpoint = 1 },
    frames = 2400,
    bot = bots.route({
        jumps = {
            { 105, dash = true },
            { 119 },
            { 170, early = 8 }, -- thorns: leave before their edge
            { 182, early = 8 },
            { 190 },
            { 215 },
            { 223 },
            { 231 },
            { 239 },
            { 256, dash = true },
            { 280 },
        },
        duck = { { 143, 157 } },
        hop = 30,
    }),
    check = bots.noHits,
    expect = function(s)
        return s.status == "won", ("status %s at x %d"):format(s.status, s.x)
    end,
})
