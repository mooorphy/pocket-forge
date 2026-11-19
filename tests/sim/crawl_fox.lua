-- Holding down while running: the fox ducks to its low height, crawls at
-- crawl speed and ignores the jump button.
local dsl = require("src.core.sim_dsl")
local config = require("src.game.config")

local crouch = config.creatures.fox.phys.crouch

return dsl.scenario({
    opts = { level = "test" },
    frames = 60,
    input = function(t)
        t.hold("down", 0, 59)
        t.hold("right", 0, 59)
        t.press("jump", 30)
    end,
    check = function(s)
        if s.frame > 1 and not s.crouch then
            return false, "stood up while down was held"
        end
    end,
    expect = function(s)
        local d = s.x - 16
        local ok = d >= crouch.speed * 0.8
            and d <= crouch.speed
            and s.y == 128 - crouch.h
            and s.h == crouch.h
        return ok, ("crawled %d px, at y %d, h %d"):format(d, s.y, s.h)
    end,
})
