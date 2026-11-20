-- The whole fight from lantern 3: into the arena, phase 1 from the left
-- ledge, phase 2 from the safe spots in the dark, until the beast is gone
-- and the level is won. No heart lost.
local dsl = require("src.core.sim_dsl")
local bots = require("tests.sim.lib.bots")
local arena = require("tests.sim.lib.arena")

return dsl.scenario({
    opts = { level = "grove", checkpoint = 3 },
    frames = 3000,
    bot = bots.chain({
        {
            bots.route({}),
            done = function(s)
                return s.arena
            end,
        },
        {
            bots.bossLedge({ ledge = arena.ledges[1], floor = arena.floor, from = arena.x0 }),
            done = function(s)
                return s.phase == 2
            end,
        },
        { bots.bossDark(arena) },
    }),
    check = bots.noHits,
    expect = function(s)
        return s.status == "won" and s.hearts == 3,
            ("status %s, phase %s, hits %s, hearts %d"):format(
                s.status,
                tostring(s.phase),
                tostring(s.hits),
                s.hearts
            )
    end,
})
