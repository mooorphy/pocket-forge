-- Standing still on the arena floor, the fox is caught by the beast's
-- first charge: it costs a heart, and the beast is not hit.
local dsl = require("src.core.sim_dsl")

return dsl.scenario({
    opts = { level = "grove", boss = 1 },
    frames = 300,
    expect = function(s)
        return s.hearts < 3 and s.hits == 0,
            ("hearts %d, hits %s"):format(s.hearts, tostring(s.hits))
    end,
})
