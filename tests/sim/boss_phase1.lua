-- The beast's phase 1 won from the left ledge: each charge passes under
-- the fox, the beast stands dazed at the near wall, a stomp on its back is
-- a hit; three hits start the roar and phase 2. No heart lost.
local dsl = require("src.core.sim_dsl")
local bots = require("tests.sim.lib.bots")

return dsl.scenario({
    opts = { level = "grove", boss = 1 },
    frames = 800,
    bot = bots.bossLedge({
        ledge = { x0 = 333, x1 = 337, top = 50 },
        floor = 54,
        from = 331,
        stop = function(s)
            return s.phase == 2
        end,
    }),
    check = function(s)
        if s.phase == 2 then
            return true
        end
        return bots.noHits(s)
    end,
    expect = function(s)
        return s.phase == 2 and s.hearts == 3,
            ("phase %s, hits %s, hearts %d, beast %s"):format(
                tostring(s.phase),
                tostring(s.hits),
                s.hearts,
                s.boss and s.boss.state or "-"
            )
    end,
})
