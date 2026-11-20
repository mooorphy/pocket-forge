-- Level 3's crown A: from lantern 1 back to the stack and up to the crown,
-- waiting at the gap for both pods to drop and the shade to drift away, a
-- dash through the shade if it is in the way, over the crumbling twigs and
-- the branch, and down from the last island over the bough to trunk 3.
-- Every crown A mote, no hit.
local dsl = require("src.core.sim_dsl")
local bots = require("tests.sim.lib.bots")

local T = 8
local MOTES = 18
local CRUMBLES = { 1, 2 }
local PODS = { 3, 4 }

local fell, dropped = {}, {}

return dsl.scenario({
    opts = { level = "grove", checkpoint = 1 },
    frames = 1200,
    bot = bots.chain({
        {
            bots.climb({ { 75, 32 }, { 81, 28 }, { 75, 24 }, { 82, 20 } }),
            done = function(s)
                return s.y + s.h == 20 * T and s.x >= 81 * T
            end,
        },
        {
            bots.waitThen(90, function(s)
                return s.pods[PODS[1]].state == "gone" and s.pods[PODS[2]].state == "gone"
            end, function() end),
            done = function(s)
                return s.pods[PODS[1]].state == "gone" and s.pods[PODS[2]].state == "gone"
            end,
        },
        {
            bots.pitShade({
                mode = "dash",
                wait = 90,
                edgeTx = 92,
                to = 99,
                go = function(_, s)
                    for _, e in ipairs(s.enemies) do
                        if e.kind == "shade" and e.y < 20 * T then
                            return e.x >= 94 * T
                        end
                    end
                    return true
                end,
            }),
            done = function(s)
                return s.x >= 98 * T and s.y + s.h == 20 * T
            end,
        },
        {
            bots.route({
                jumps = {
                    { 102, hold = 1, early = 5 },
                    { 106, hold = 1, early = 5 },
                    { 110, hold = 1, early = 5 },
                },
                stop = function(s)
                    return s.y + s.h == 36 * T
                end,
            }),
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
        local ok = s.y + s.h == 36 * T
            and s.x >= 132 * T
            and s.motes == MOTES
            and nFell == #CRUMBLES
            and nDropped == #PODS
        return ok,
            ("at %d,%d, motes %d, %d crumbles fell, %d pods dropped"):format(
                s.x,
                s.y,
                s.motes,
                nFell,
                nDropped
            )
    end,
})
