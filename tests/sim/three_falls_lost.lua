-- Running into the wide pit three times uses up the hearts: the level is
-- lost.
local dsl = require("src.core.sim_dsl")

return dsl.scenario({
    opts = { creature = "fox", checkpoint = 1 },
    frames = 900,
    input = function(t)
        t.hold("right", 0, 899)
    end,
    expect = function(s)
        return s.status == "lost" and s.hearts == 0,
            ("status %s, hearts %d"):format(s.status, s.hearts)
    end,
})
