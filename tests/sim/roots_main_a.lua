-- Level 2's main path from the start to lantern 1: the entry tunnel, down
-- the shaft, over the stub, the crawler stomped, the thorns jumped once the
-- shade over them drifts right, a dash through the shade over the 7-tile
-- pit, past both pods, and a dash through the crawler in the one-tile
-- tunnel, without a hit.
local dsl = require("src.core.sim_dsl")
local bots = require("tests.sim.lib.bots")

local T = 8

return dsl.scenario({
    opts = { level = "roots" },
    frames = 1300,
    bot = bots.chain({
        {
            bots.route({}),
            done = function(s)
                return s.x >= 53 * T and s.y + s.h == 30 * T
            end,
        },
        {
            bots.waitThen(53, function(s)
                local e = bots.enemyNear(s, "crawler", 63, 48)
                return e and e.x >= 64 * T
            end, bots.route({ jumps = { { 57, hold = 8 } }, hop = 30 })),
            done = function(s)
                return s.defeated >= 1
            end,
        },
        {
            bots.pitShade({
                mode = "dash",
                wait = 65,
                edgeTx = 69,
                to = 74,
                go = function()
                    return true
                end,
            }),
            done = function(s)
                return s.x >= 73 * T and s.y + s.h == 30 * T
            end,
        },
        {
            bots.pitShade({
                mode = "dash",
                wait = 79,
                edgeTx = 82,
                to = 92,
                go = function(e)
                    return e.x >= 86 * T
                end,
            }),
            done = function(s)
                return s.x >= 91 * T and s.y + s.h == 30 * T
            end,
        },
        {
            bots.waitPods(function(s)
                return s.x >= 111 * T
            end),
            done = function(s)
                return s.x >= 111 * T
            end,
        },
        {
            bots.tunnelDash(20),
            done = function(s)
                return s.defeated >= 4
            end,
        },
        {
            bots.route({
                jumps = { { 124, hold = 8 } },
                stop = function(s)
                    return s.checkpoint >= 1
                end,
            }),
        },
    }),
    check = bots.noHits,
    expect = function(s)
        return s.checkpoint == 1, ("checkpoint %d at x %d"):format(s.checkpoint, s.x)
    end,
})
