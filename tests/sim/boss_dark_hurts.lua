-- Standing on the arena floor, off the marked safe spots, the fox is
-- caught by the first low sweep out of the dark.
local dsl = require("src.core.sim_dsl")

return dsl.scenario({
    opts = { level = "grove", boss = 2 },
    frames = 240,
    expect = function(s)
        return s.hearts < 3 and s.hits == 0,
            ("hearts %d, hits %s"):format(s.hearts, tostring(s.hits))
    end,
})
