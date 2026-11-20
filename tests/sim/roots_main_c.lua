-- Level 2's main path from lantern 2 to the great lantern: the crawler
-- between the thorns (stomped), a dash through the shades over the 6-tile
-- pit, the crumbling bridge (waiting on solid ground for each pod to drop),
-- the leaf lift up the climb, the islands and the crawler on the exit
-- floor (stomped), without a hit.
local dsl = require("src.core.sim_dsl")
local bots = require("tests.sim.lib.bots")

local T = 8
local LIFT = 9 -- the climb's leaf lift in the snapshot's plats
local POD1, POD2 = 5, 6 -- the bridge's pods in the snapshot's pods

-- Waits for a pod to drop (standing in its reach on solid ground) and
-- shatter before crossing under it.
local function podGone(i)
    return function(s)
        return s.pods[i].state == "gone"
    end
end

local function onFloor(tx, row)
    return function(s)
        return s.x >= tx * T and s.y + s.h == row * T
    end
end

return dsl.scenario({
    opts = { level = "roots", checkpoint = 2 },
    frames = 1400,
    bot = bots.chain({
        {
            bots.route({ jumps = { { 246, early = 8 } }, hop = 30 }),
            done = function(s)
                return s.defeated >= 1
            end,
        },
        {
            bots.route({ jumps = { { 258, early = 8 } } }),
            done = onFloor(263, 38),
        },
        {
            bots.pitShade({
                mode = "dash",
                wait = 266,
                edgeTx = 270,
                to = 279,
                go = function()
                    return true
                end,
            }),
            done = onFloor(278, 38),
        },
        {
            bots.waitThen(
                285,
                podGone(POD1),
                bots.route({ jumps = { { 286, hold = 6 }, { 291, hold = 6 } } })
            ),
            done = onFloor(294, 38),
        },
        {
            bots.waitThen(
                296,
                podGone(POD2),
                bots.route({ jumps = { { 297, hold = 6 }, { 302, hold = 6 }, { 308, hold = 8 } } })
            ),
            done = onFloor(340, 38),
        },
        {
            bots.ride({
                plat = LIFT,
                wait = 351,
                hop = true,
                board = { x = 353 * T, y = 37 * T },
                leave = { x = 353 * T, y = 28 * T },
                to = 358,
            }),
            done = onFloor(357, 28),
        },
        {
            bots.route({ jumps = { { 362 }, { 373 } }, hop = 30 }),
        },
    }),
    check = bots.noHits,
    expect = function(s)
        return s.status == "won",
            ("status %s, defeated %d at x %d"):format(s.status, s.defeated, s.x)
    end,
})
