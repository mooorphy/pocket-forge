-- Level 1's main path from lantern 1 to lantern 2: the dash pit, ducking
-- under the low shade, past the lift, the leaf ferry over the pit, the
-- crawler (stomped) and the stub, without a hit.
local dsl = require("src.core.sim_dsl")
local bots = require("tests.sim.lib.bots")

local T = 8
local FERRY = 7 -- the ferry leaf's index in the snapshot's plats

return dsl.scenario({
    opts = { level = "edge", checkpoint = 1 },
    frames = 1500,
    bot = bots.chain({
        {
            bots.route({ jumps = { { 126, dash = true } }, duck = { { 138, 147 } } }),
            done = function(s)
                return s.x >= 160 * T
            end,
        },
        {
            bots.ride({
                plat = FERRY,
                wait = 168,
                board = { x = 170 * T, y = 33 * T },
                leave = { x = 183 * T, y = 33 * T },
                to = 188,
            }),
            done = function(s)
                return s.x >= 187 * T and s.y + s.h == 33 * T
            end,
        },
        {
            bots.route({
                jumps = { { 212 } },
                hop = 30,
                stop = function(s)
                    return s.checkpoint >= 2
                end,
            }),
        },
    }),
    check = bots.noHits,
    expect = function(s)
        return s.checkpoint == 2 and s.defeated == 1,
            ("checkpoint %d, defeated %d at x %d"):format(s.checkpoint, s.defeated, s.x)
    end,
})
