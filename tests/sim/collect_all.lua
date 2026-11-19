-- Walking right along the bottom row collects three motes in a line and wins.
local dsl = require("src.core.sim_dsl")

return dsl.scenario({
    opts = {
        start = { x = 30, y = 120 },
        motes = { { 60, 121 }, { 110, 121 }, { 160, 121 } },
    },
    frames = 300,
    input = function(t)
        t.hold("right", 0, 299)
    end,
    expect = function(s)
        if s.status ~= "won" or s.score ~= 3 then
            return false, ("status %s, score %d, expected won with 3"):format(s.status, s.score)
        end
        return true
    end,
})
