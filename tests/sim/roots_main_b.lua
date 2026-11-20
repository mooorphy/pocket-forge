-- Level 2's main path from lantern 1 to lantern 2: the leaf ferry over the
-- 20-tile chasm, ducking under the low shade while riding, a dash through
-- the shade over the 11-tile pit, a crawl under the low shade in the
-- corridor, and down the islands to the deep cavern, without a hit.
local dsl = require("src.core.sim_dsl")
local bots = require("tests.sim.lib.bots")

local T = 8
local FERRY = 3 -- the ferry leaf's index in the snapshot's plats

return dsl.scenario({
    opts = { level = "roots", checkpoint = 1 },
    frames = 1500,
    bot = bots.chain({
        {
            bots.ride({
                plat = FERRY,
                wait = 140,
                board = { x = 142 * T, y = 30 * T },
                leave = { x = 159 * T, y = 30 * T },
                to = 163,
                duck = 20,
            }),
            done = function(s)
                return s.x >= 163 * T and s.y + s.h == 30 * T
            end,
        },
        {
            bots.pitShade({
                mode = "dash",
                wait = 172,
                edgeTx = 176,
                to = 190,
                go = function()
                    return true
                end,
            }),
            done = function(s)
                return s.x >= 189 * T and s.y + s.h == 30 * T
            end,
        },
        {
            bots.route({
                duck = { { 194, 207 } },
                jumps = { { 210, hold = 6 }, { 217, hold = 6 }, { 224, hold = 6 } },
                stop = function(s)
                    return s.checkpoint >= 2
                end,
            }),
        },
    }),
    check = bots.noHits,
    expect = function(s)
        return s.checkpoint == 2, ("checkpoint %d at x %d"):format(s.checkpoint, s.x)
    end,
})
