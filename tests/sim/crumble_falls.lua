-- Standing on the high crumbling branch: it shakes, falls and drops the
-- fox (with the mote taken) onto the floor; 3 s later it is back.
local dsl = require("src.core.sim_dsl")
local bots = require("tests.sim.lib.bots")

local T = 8

local fell = false

return dsl.scenario({
    opts = { level = "test", checkpoint = 6 },
    frames = 600,
    bot = bots.climb({ { 172, 16 }, { 175, 12 } }),
    check = function(s)
        fell = fell or s.plats[7].state == "fall"
        return bots.noHits(s)
    end,
    expect = function(s)
        local ok = fell and s.motes == 1 and s.y + s.h == 16 * T and s.plats[7].state == "solid"
        return ok,
            ("fell %s, motes %d, at %d,%d, branch %s"):format(
                tostring(fell),
                s.motes,
                s.x,
                s.y,
                s.plats[7].state
            )
    end,
})
