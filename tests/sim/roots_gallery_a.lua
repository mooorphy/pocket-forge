-- Level 2's gallery A: from the start a run jump off the entry across the
-- shaft into the gallery, a crawl under the low shade in the corridor, the
-- tunnel, past both pods, over the crumbling roots, and down the hole to
-- lantern 1. Every entry and gallery mote, no hit.
local dsl = require("src.core.sim_dsl")
local bots = require("tests.sim.lib.bots")

local T = 8
local MOTES = 24 -- 6 in the entry, 18 in the gallery
local CRUMBLES = { 1, 2 }
local PODS = { 3, 4 }

local fell, dropped = {}, {}

return dsl.scenario({
    opts = { level = "roots" },
    frames = 950,
    bot = bots.chain({
        {
            bots.route({ jumps = { { 35 } } }),
            done = function(s)
                return s.x >= 46 * T and s.y + s.h == 19 * T
            end,
        },
        {
            bots.route({ duck = { { 57, 69 } } }),
            done = function(s)
                return s.x >= 82 * T
            end,
        },
        {
            bots.waitPods(function(s)
                return s.x >= 97 * T
            end),
            done = function(s)
                return s.x >= 97 * T
            end,
        },
        {
            bots.route({
                stop = function(s)
                    return s.checkpoint >= 1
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
        local ok = s.checkpoint == 1
            and s.motes == MOTES
            and nFell == #CRUMBLES
            and nDropped == #PODS
        return ok,
            ("checkpoint %d, motes %d, %d crumbles fell, %d pods dropped"):format(
                s.checkpoint,
                s.motes,
                nFell,
                nDropped
            )
    end,
})
