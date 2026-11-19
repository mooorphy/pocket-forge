-- From the lantern off the top ledge, down the shaft to the great lantern.
-- The camera looks down during the drop (the feet ride high on the screen)
-- and keeps the fox on screen.
local dsl = require("src.core.sim_dsl")
local config = require("src.game.config")
local bots = require("tests.sim.lib.bots")

local T = config.T
local cam = config.camera
local goalX = 51 * T + 2
local lookedDown = false

return dsl.scenario({
    opts = { level = "climb", checkpoint = 1 },
    frames = 400,
    bot = function(s, _, t)
        if s.x < goalX then
            t.down("right")
        end
    end,
    check = function(s)
        if s.y + s.h - s.camY <= cam.deadBottom - cam.lookDown.max + 2 then
            lookedDown = true
        end
        return bots.onScreen(s)
    end,
    expect = function(s)
        return s.status == "won" and lookedDown,
            ("status %s at %d,%d, looked down %s"):format(s.status, s.x, s.y, tostring(lookedDown))
    end,
})
