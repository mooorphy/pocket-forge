-- A dash covers more ground than walking for the same frames.
local dsl = require("src.core.sim_dsl")

local open = { start = { x = 20, y = 130 }, motes = { { 190, 20 }, { 180, 20 }, { 170, 20 } } }

return dsl.scenario({
    opts = open,
    frames = 30,
    input = function(t)
        t.hold("right", 0, 29)
        t.press("dash", 0)
    end,
    expect = function(s)
        local walked = 20 + 60 * 30 / 60
        if s.x <= walked + 10 then
            return false, ("x %.1f, expected well past walking (%.1f)"):format(s.x, walked)
        end
        return true
    end,
})
