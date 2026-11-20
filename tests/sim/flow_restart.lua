-- Restart level from the pause menu: the motes taken and the time go, the
-- fox is back at the start with full hearts.
local dsl = require("src.core.sim_dsl")

local startX, before

return dsl.scenario({
    opts = { level = "edge" },
    frames = 160, -- the fade switches at 155, the world waits for its end
    input = function(t)
        t.hold("right", 0, 119)
        t.press("pause", 125)
        t.press("down", 130)
        t.press("down", 135)
        t.press("confirm", 140)
    end,
    check = function(s, frame)
        if frame == 0 then
            startX = s.x
        elseif frame == 124 then
            before = s.motes
        end
    end,
    expect = function(s)
        local ok = before > 0 and s.scene == "level" and s.motes == 0 and s.x == startX
        return ok and s.time == 0 and s.hearts == 3,
            ("motes %d (had %d), x %d (start %d), time %.2f"):format(
                s.motes,
                before,
                s.x,
                startX,
                s.time
            )
    end,
})
