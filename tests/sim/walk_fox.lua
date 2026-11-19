-- One second of running: full speed after the acceleration.
local dsl = require("src.core.sim_dsl")
local config = require("src.game.config")

local run = config.creatures.fox.phys.run

return dsl.scenario({
    opts = { creature = "fox" },
    frames = 60,
    input = function(t)
        t.hold("right", 0, 59)
    end,
    expect = function(s)
        local d = s.x - 16
        return d >= run * 0.85 and d <= run, ("ran %d px, run speed %d"):format(d, run)
    end,
})
