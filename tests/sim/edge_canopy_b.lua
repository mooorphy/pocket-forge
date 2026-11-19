-- Level 1's canopy B: from lantern 1 over the dash pit and under the low
-- shade, up the leaf lift onto the first dirt island, a dash through the
-- shade over the gap, past both pods, over the crumbling branches, the
-- jump plus dash into the cache, then down to the left and on to lantern
-- 2. All 14 canopy motes (the 4 cache motes among them), no hit.
local dsl = require("src.core.sim_dsl")
local bots = require("tests.sim.lib.bots")

local T = 8
local LIFT = 3 -- the lift leaf's index in the snapshot's plats
local CRUMBLES = { 4, 5, 6 }
local PODS = { 3, 4 }
local CANOPY_MOTES = 14

local base, fell, dropped = nil, {}, {}

return dsl.scenario({
    opts = { level = "edge", checkpoint = 1 },
    frames = 2400,
    bot = bots.chain({
        {
            bots.route({ jumps = { { 126, dash = true } }, duck = { { 138, 147 } } }),
            done = function(s)
                return s.x >= 148 * T
            end,
        },
        {
            bots.ride({
                plat = LIFT,
                wait = 150,
                hop = true,
                board = { x = 152 * T, y = 32 * T },
                leave = { x = 152 * T, y = 17 * T },
                to = 158,
            }),
            done = function(s)
                return s.x >= 157 * T and s.y + s.h == 17 * T
            end,
        },
        {
            bots.pitShade({
                mode = "dash",
                wait = 158,
                edgeTx = 163,
                to = 172,
                go = function(e)
                    return e.x >= 166 * T
                end,
            }),
            done = function(s)
                return s.x >= 171 * T and s.y + s.h == 17 * T
            end,
        },
        {
            bots.waitPods(function(s)
                return s.x >= 186 * T
            end),
            done = function(s)
                return s.x >= 186 * T
            end,
        },
        {
            bots.route({
                jumps = {
                    { 187, hold = 1 },
                    { 192, hold = 1 },
                    { 197, hold = 1 },
                    { 206, dash = true },
                },
            }),
            done = function(s)
                return s.y + s.h == 14 * T
            end,
        },
        {
            function(_, _, t)
                t.down("right")
            end,
            done = function(s)
                return s.x >= 219 * T
            end,
        },
        {
            function(_, _, t)
                t.down("left")
            end,
            done = function(s)
                return s.y + s.h == 33 * T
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
    check = function(s)
        if not base and s.x >= 149 * T then
            base = s.motes
        end
        for _, i in ipairs(CRUMBLES) do
            fell[i] = fell[i] or s.plats[i].state == "fall"
        end
        for _, i in ipairs(PODS) do
            dropped[i] = dropped[i] or s.pods[i].state == "drop"
        end
        return bots.noHits(s)
    end,
    expect = function(s)
        local canopy = s.motes - (base or 0)
        local nFell, nDropped = bots.count(fell, CRUMBLES), bots.count(dropped, PODS)
        local ok = s.checkpoint == 2
            and canopy == CANOPY_MOTES
            and nFell == #CRUMBLES
            and nDropped == #PODS
        return ok,
            ("checkpoint %d, canopy motes %d, %d crumbles fell, %d pods dropped"):format(
                s.checkpoint,
                canopy,
                nFell,
                nDropped
            )
    end,
})
