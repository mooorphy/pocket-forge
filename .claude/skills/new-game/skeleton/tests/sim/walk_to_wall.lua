-- From the title into play, then right until the screen edge stops the
-- square.
local dsl = require("src.core.sim_dsl")
local config = require("src.game.config")
local engineConfig = require("src.config")

return dsl.scenario({
    frames = 300,
    input = function(t)
        t.press("confirm", 10)
        t.hold("right", 20, 299)
    end,
    expect = function(s)
        local edge = engineConfig.VW - config.player.size
        return s.scene == "play" and s.x == edge and s.y == config.player.startY,
            ("scene %s, x %d (edge %d), y %d"):format(s.scene, s.x, edge, s.y)
    end,
})
