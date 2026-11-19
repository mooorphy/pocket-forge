-- Level 1's canopy A: from the start up the stack (branch, dirt step,
-- branch), along the dirt islands past both thorn pods (waiting for each
-- to drop), over the two crumbling branches onto the last island, down to
-- lantern 1. All 12 canopy motes, no hit.
local dsl = require("src.core.sim_dsl")
local bots = require("tests.sim.lib.bots")

local T = 8
local CRUMBLES = { 1, 2 } -- canopy A's crumbling branches in the snapshot's plats
local PODS = { 1, 2 }
local CANOPY_MOTES = 12

local base, fell, dropped = nil, {}, {}

return dsl.scenario({
    opts = { level = "edge" },
    frames = 1500,
    bot = bots.chain({
        {
            bots.route({ jumps = { { 18 }, { 26 }, { 34 }, { 49 } } }),
            done = function(s)
                return s.x >= 56 * T and s.y + s.h == 33 * T
            end,
        },
        {
            bots.climb({ { 60, 29 }, { 64, 25 }, { 68, 21 }, { 72, 17 } }, nil, 5 * T),
            done = function(s)
                return s.x >= 72 * T and s.y + s.h == 17 * T
            end,
        },
        {
            bots.waitPods(function(s)
                return s.x >= 95 * T
            end),
            done = function(s)
                return s.x >= 95 * T
            end,
        },
        {
            bots.route({
                jumps = { { 96, hold = 1 }, { 101, hold = 1 }, { 106, hold = 1 } },
                stop = function(s)
                    return s.checkpoint >= 1
                end,
            }),
        },
    }),
    check = function(s)
        if not base and s.x >= 56 * T then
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
        local ok = s.checkpoint == 1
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
