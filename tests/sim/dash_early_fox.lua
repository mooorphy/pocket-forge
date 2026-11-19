-- Human timing: jumping 8 px early and dashing right after the jump still
-- clears the wide pit (the dash pauses the jump arc instead of ending it).
local dsl = require("src.core.sim_dsl")
local bots = require("tests.sim.lib.bots")

local FAR_SIDE = 45 * 8

return dsl.scenario({
    opts = { creature = "fox", checkpoint = 1 },
    frames = 240,
    bot = bots.cross({
        creature = "fox",
        edgeTx = 35,
        ability = "dash",
        early = 8,
        abilityAt = 2,
        stop = function(s)
            return s.x >= FAR_SIDE + 4
        end,
    }),
    check = bots.noHits,
    expect = function(s)
        return s.x >= FAR_SIDE and s.y == 121, ("ended at %d,%d"):format(s.x, s.y)
    end,
})
