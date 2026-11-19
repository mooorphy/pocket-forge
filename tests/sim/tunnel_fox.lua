-- The fox fits through the one-tile tunnel and takes the mote cache inside.
local dsl = require("src.core.sim_dsl")
local bots = require("tests.sim.lib.bots")

return dsl.scenario({
    opts = { creature = "fox", checkpoint = 3 },
    frames = 100,
    input = function(t)
        t.hold("right", 0, 99)
    end,
    check = bots.noHits,
    expect = function(s)
        return s.motes == 3 and s.x > 82 * 8 and s.y == 121,
            ("motes %d at %d,%d"):format(s.motes, s.x, s.y)
    end,
})
