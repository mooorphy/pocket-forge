-- Level 3's main path from lantern 2 into the arena: down onto the
-- crawler on the first island (stomped), the second island under the
-- shade, the leaf down to the floor, past the pods under the log, over the
-- pit under the shade, a crawl under the low shade, lantern 3, and through
-- the arena door until it shuts and the fight starts, without a hit.
local dsl = require("src.core.sim_dsl")
local bots = require("tests.sim.lib.bots")

local T = 8
local LEAF = 9 -- the descent's leaf in the snapshot's plats

local function onFloor(tx, row)
    return function(s)
        return s.x >= tx * T and s.y + s.h == row * T
    end
end

return dsl.scenario({
    opts = { level = "grove", checkpoint = 2 },
    frames = 1340,
    bot = bots.chain({
        {
            bots.waitThen(233, function(s)
                local e = bots.enemyNear(s, "crawler", 241, 32)
                return e and e.x <= 240 * T
            end, bots.stomp(1, 80)),
            done = function(s)
                return s.defeated >= 1 and s.y + s.h == 40 * T
            end,
        },
        {
            bots.route({ jumps = { { 245, hold = 4 } } }),
            done = onFloor(250, 44),
        },
        {
            bots.ride({
                plat = LEAF,
                wait = 254,
                hop = true,
                board = { x = 256 * T, y = 43 * T },
                leave = { x = 264 * T, y = 53 * T },
                to = 270,
            }),
            done = onFloor(269, 54),
        },
        {
            bots.waitPods(function(s)
                return s.x >= 285 * T
            end),
            done = onFloor(285, 54),
        },
        {
            bots.pitShade({
                mode = "stomp",
                wait = 286,
                edgeTx = 290,
                to = 299,
                go = function(e)
                    return e.x >= 292 * T
                end,
            }),
            done = onFloor(298, 54),
        },
        {
            bots.route({
                duck = { { 302, 309 } },
                stop = function(s)
                    return s.arena
                end,
            }),
        },
    }),
    check = function(s)
        if not s.arena then
            return bots.noHits(s)
        end
    end,
    expect = function(s)
        return s.arena and s.checkpoint == 3,
            ("arena %s, checkpoint %d at x %d"):format(tostring(s.arena), s.checkpoint, s.x)
    end,
})
