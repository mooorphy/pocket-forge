-- From the last lantern through the tunnel to the great lantern.
local dsl = require("src.core.sim_dsl")
local bots = require("tests.sim.lib.bots")

return dsl.scenario({
    opts = { creature = "fox", checkpoint = 3 },
    frames = 400,
    input = function(t)
        t.hold("right", 0, 399)
    end,
    check = bots.noHits,
    expect = function(s)
        return s.status == "won", "status " .. s.status
    end,
})
