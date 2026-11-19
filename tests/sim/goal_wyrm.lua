-- From the last lantern over the tunnel block to the great lantern.
local dsl = require("src.core.sim_dsl")
local bots = require("tests.sim.lib.bots")

return dsl.scenario({
    opts = { creature = "wyrm", checkpoint = 3 },
    frames = 500,
    bot = bots.cross({ creature = "wyrm", edgeTx = 74 }),
    check = bots.noHits,
    expect = function(s)
        return s.status == "won", "status " .. s.status
    end,
})
