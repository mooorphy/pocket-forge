-- The wyrm is too tall for the tunnel: walking stops at its mouth.
local dsl = require("src.core.sim_dsl")

return dsl.scenario({
    opts = { creature = "wyrm", checkpoint = 3 },
    frames = 120,
    input = function(t)
        t.hold("right", 0, 119)
    end,
    expect = function(s)
        return s.x == 74 * 8 - 9 and s.motes == 0,
            ("stopped at %d with %d motes"):format(s.x, s.motes)
    end,
})
