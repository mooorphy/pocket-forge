-- A flutter-shade over the 10-tile pit: jumping onto it mid-pit, the
-- bounce and a fresh air dash carry the fox to the far side.
local dsl = require("src.core.sim_dsl")
local bots = require("tests.sim.lib.bots")

local T = 8

return dsl.scenario({
    opts = { level = "test", checkpoint = 8 },
    frames = 600,
    bot = bots.pitShade({
        mode = "stomp",
        wait = 223,
        edgeTx = 226,
        to = 238,
        go = function(e)
            return e.x >= 230 * T
        end,
    }),
    check = bots.noHits,
    expect = function(s)
        local ok = s.defeated == 1 and s.x >= 237 * T and s.y + s.h == 16 * T
        return ok, ("defeated %d at %d,%d"):format(s.defeated, s.x, s.y)
    end,
})
