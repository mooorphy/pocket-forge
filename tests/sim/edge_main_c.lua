-- Level 1's main path from lantern 2 to the great lantern: thorns around a
-- crawler (stomped), the shade over the 6-tile pit (stomped mid-pit), the
-- branch bridge and the last dash pit, without a hit.
local dsl = require("src.core.sim_dsl")
local bots = require("tests.sim.lib.bots")

local T = 8

local function onFloor(tx)
    return function(s)
        return s.x >= tx * T and s.y + s.h == 33 * T
    end
end

return dsl.scenario({
    opts = { level = "edge", checkpoint = 2 },
    frames = 1500,
    bot = bots.chain({
        {
            bots.route({ jumps = { { 226, early = 8 } }, hop = 30 }),
            done = function(s)
                return s.defeated >= 1
            end,
        },
        {
            bots.route({ jumps = { { 238, early = 8 } } }),
            done = onFloor(244),
        },
        {
            bots.pitShade({
                mode = "stomp",
                wait = 247,
                edgeTx = 250,
                to = 258,
                go = function(e)
                    return e.x >= 252 * T
                end,
            }),
            done = onFloor(257),
        },
        {
            bots.route({
                jumps = { { 265 }, { 273 }, { 281 }, { 289 }, { 302, dash = true }, { 322 } },
            }),
        },
    }),
    check = bots.noHits,
    expect = function(s)
        return s.status == "won" and s.defeated == 2,
            ("status %s, defeated %d at x %d"):format(s.status, s.defeated, s.x)
    end,
})
