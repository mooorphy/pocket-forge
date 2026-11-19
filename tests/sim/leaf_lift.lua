-- The leaf lift carries the fox from the floor up to the ledge nine rows
-- higher, out of jump reach, and the fox takes the mote there.
local dsl = require("src.core.sim_dsl")
local bots = require("tests.sim.lib.bots")

local T = 8

return dsl.scenario({
    opts = { level = "test", at = 133 },
    frames = 900,
    bot = bots.ride({
        plat = 2,
        wait = 136,
        hop = true,
        board = { x = 138 * T, y = 15 * T },
        leave = { x = 138 * T, y = 7 * T },
        to = 145,
    }),
    check = function(s)
        local ok, msg = bots.noHits(s)
        if ok == false then
            return ok, msg
        end
        return bots.onScreen(s)
    end,
    expect = function(s)
        local ok = s.motes == 1 and s.y + s.h == 7 * T
        return ok, ("motes %d at %d,%d"):format(s.motes, s.x, s.y)
    end,
})
