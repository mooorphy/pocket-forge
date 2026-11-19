-- Walking up to the first thorn pod and standing under it costs a heart.
local dsl = require("src.core.sim_dsl")
local bots = require("tests.sim.lib.bots")
local config = require("src.game.config")

return dsl.scenario({
    opts = { level = "test", checkpoint = 7 },
    frames = 240,
    bot = bots.climb({ { 193, 16 } }),
    expect = function(s)
        return s.hearts == config.hearts - 1, ("hearts %d"):format(s.hearts)
    end,
})
