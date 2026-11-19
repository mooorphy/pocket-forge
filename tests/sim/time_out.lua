-- Standing still runs out the clock: lost after the time limit, not before.
local dsl = require("src.core.sim_dsl")
local config = require("src.game.config")
local engineConfig = require("src.config")

local limit = config.timeLimit * engineConfig.FPS

return dsl.scenario({
    frames = limit + 10,
    check = function(s, frame)
        if s.status ~= "running" and frame < limit - 2 then
            return false, ("ended early: %s"):format(s.status)
        end
    end,
    expect = function(s)
        if s.status ~= "lost" or s.score ~= 0 then
            return false, ("status %s, score %d, expected lost with 0"):format(s.status, s.score)
        end
        return true
    end,
})
