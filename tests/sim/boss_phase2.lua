-- The beast's phase 2 won in the dark: before each lunge the fox goes to
-- a marked safe spot, after the lunge it stomps or dashes into the open
-- beast; three hits, the beast dissolves and the level is won. No heart
-- lost.
local dsl = require("src.core.sim_dsl")
local bots = require("tests.sim.lib.bots")
local arena = require("tests.sim.lib.arena")

return dsl.scenario({
    opts = { level = "grove", boss = 2 },
    frames = 2400,
    bot = bots.bossDark(arena),
    check = bots.noHits,
    expect = function(s)
        return s.status == "won" and s.hearts == 3,
            ("status %s, hits %s, hearts %d, beast %s"):format(
                s.status,
                tostring(s.hits),
                s.hearts,
                s.boss and s.boss.state or "-"
            )
    end,
})
