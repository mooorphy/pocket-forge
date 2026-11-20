-- Start pauses a running level: while the pause menu is open the fox, the
-- clock and the enemies hold still whatever is held; B resumes and the
-- run goes on.
local dsl = require("src.core.sim_dsl")

local held

return dsl.scenario({
    opts = { level = "edge" },
    frames = 160,
    input = function(t)
        t.hold("right", 0, 159)
        t.press("pause", 30)
        t.press("back", 120)
    end,
    check = function(s, frame)
        if frame == 31 then
            held = { x = s.x, time = s.time, enemy = s.enemies[1] and s.enemies[1].x }
        elseif frame > 31 and frame < 120 then
            if s.scene ~= "pause" then
                return false, "not paused"
            end
            local enemy = s.enemies[1] and s.enemies[1].x
            if s.x ~= held.x or s.time ~= held.time or enemy ~= held.enemy then
                return false, "the world moved while paused"
            end
        end
    end,
    expect = function(s)
        return s.scene == "level" and s.x > held.x + 20,
            ("ran on to %d from %d"):format(s.x, held.x)
    end,
})
