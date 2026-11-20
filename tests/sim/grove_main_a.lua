-- Level 3's main path from the start to lantern 1: the crawler between
-- the thorns (stomped), the jump over the far thorns lands on the low
-- shade (a stomp; the bot would duck under it otherwise), past the pods
-- under the log, up the islands of trunk 1 with the crawler on the branch
-- stomped, and under the shade on the trunk top, without a hit.
local dsl = require("src.core.sim_dsl")
local bots = require("tests.sim.lib.bots")

local T = 8

local function onFloor(tx, row)
    return function(s)
        return s.x >= tx * T and s.y + s.h == row * T
    end
end

local function standing(tx, row)
    return function(s)
        return math.abs(s.x + 3 - (tx + 0.5) * T) <= T and s.y + s.h == row * T
    end
end

return dsl.scenario({
    opts = { level = "grove" },
    frames = 1050,
    bot = bots.chain({
        {
            bots.waitThen(14, function(s)
                local e = bots.enemyNear(s, "crawler", 24, 48)
                return e and e.x >= 27 * T
            end, bots.route({ jumps = { { 18, early = 8 } }, hop = 30 })),
            done = function(s)
                return s.defeated >= 1
            end,
        },
        {
            bots.route({ jumps = { { 30, early = 8 } } }),
            done = onFloor(33, 54),
        },
        {
            bots.route({ duck = { { 34, 42 } } }),
            done = onFloor(43, 54),
        },
        {
            bots.waitPods(function(s)
                return s.x >= 55 * T
            end),
            done = onFloor(55, 54),
        },
        {
            bots.climb({ { 62, 50 }, { 68, 46 } }),
            done = standing(68, 46),
        },
        {
            bots.waitThen(66, function(s)
                local e = bots.enemyNear(s, "crawler", 60, 24)
                return e and e.x <= 60 * T
            end, bots.stomp(-1, 80)),
            done = function(s)
                return s.y + s.h == 42 * T
            end,
        },
        {
            bots.climb({ { 68, 38 }, { 75, 36 } }, nil, 7 * T),
            done = onFloor(74, 36),
        },
        {
            bots.route({
                stop = function(s)
                    return s.checkpoint >= 1
                end,
            }),
        },
    }),
    check = bots.noHits,
    expect = function(s)
        return s.checkpoint == 1 and s.defeated == 3,
            ("checkpoint %d, defeated %d at x %d"):format(s.checkpoint, s.defeated, s.x)
    end,
})
