-- Level 2's gallery B: from lantern 2 up the leaf lift, the tunnel through
-- the root knot, a dash through the shade over the hole, past both pods,
-- over the crumbling roots, a crawl under the low shade in the corridor,
-- the jump plus dash onto the cache ledge, and down to the main path left
-- of the stub. Every gallery mote (the 4 cache motes among them), no hit.
local dsl = require("src.core.sim_dsl")
local bots = require("tests.sim.lib.bots")

local T = 8
local LIFT = 6 -- gallery B's leaf lift in the snapshot's plats
local CRUMBLES = { 7, 8 }
local PODS = { 7, 8 }
local MOTES = 19

local fell, dropped = {}, {}

local function onFloor(tx, row)
    return function(s)
        return s.x >= tx * T and s.y + s.h == row * T
    end
end

return dsl.scenario({
    opts = { level = "roots", checkpoint = 2 },
    frames = 1350,
    bot = bots.chain({
        {
            bots.ride({
                plat = LIFT,
                wait = 239,
                hop = true,
                board = { x = 241 * T, y = 37 * T },
                leave = { x = 241 * T, y = 27 * T },
                to = 246,
            }),
            done = onFloor(245, 27),
        },
        {
            bots.route({}),
            done = onFloor(257, 27),
        },
        {
            bots.pitShade({
                mode = "dash",
                wait = 257,
                edgeTx = 261,
                to = 267,
                go = function()
                    return true
                end,
            }),
            done = onFloor(267, 27),
        },
        {
            bots.waitPods(function(s)
                return s.x >= 277 * T
            end),
            done = function(s)
                return s.x >= 277 * T
            end,
        },
        {
            bots.route({ duck = { { 291, 301 } }, jumps = { { 321, dash = true } } }),
            done = function(s)
                return s.y + s.h == 24 * T
            end,
        },
        {
            function(_, _, t)
                t.down("right")
            end,
            done = function(s)
                return s.x >= 334 * T - 7
            end,
        },
        {
            function(s, _, t)
                if s.y + s.h < 38 * T then
                    t.down("left")
                end
            end,
        },
    }),
    check = function(s)
        for _, i in ipairs(CRUMBLES) do
            fell[i] = fell[i] or s.plats[i].state == "fall"
        end
        for _, i in ipairs(PODS) do
            dropped[i] = dropped[i] or s.pods[i].state == "drop"
        end
        return bots.noHits(s)
    end,
    expect = function(s)
        local nFell, nDropped = bots.count(fell, CRUMBLES), bots.count(dropped, PODS)
        local ok = s.y + s.h == 38 * T
            and s.motes == MOTES
            and nFell == #CRUMBLES
            and nDropped == #PODS
        return ok,
            ("feet row %d, motes %d, %d crumbles fell, %d pods dropped"):format(
                (s.y + s.h) / T,
                s.motes,
                nFell,
                nDropped
            )
    end,
})
