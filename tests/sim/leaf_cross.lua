-- The glowing leaf ferries the fox across the 16-tile pit: wait at the
-- edge for it, ride it, step off on the far side.
local dsl = require("src.core.sim_dsl")
local bots = require("tests.sim.lib.bots")

local T = 8

return dsl.scenario({
    opts = { level = "test", checkpoint = 5 },
    frames = 900,
    bot = bots.ride({
        plat = 1,
        wait = 112,
        board = { x = 114 * T, y = 16 * T },
        leave = { x = 127 * T, y = 16 * T },
        to = 133,
    }),
    check = bots.noHits,
    expect = function(s)
        local ok = s.x >= 132 * T and s.y + s.h == 16 * T
        return ok, ("at %d,%d"):format(s.x, s.y)
    end,
})
