-- The climb level from the floor up the stack of branches to the lantern
-- on the top ledge; the camera keeps the fox on screen all the way.
local dsl = require("src.core.sim_dsl")
local bots = require("tests.sim.lib.bots")

return dsl.scenario({
    opts = { level = "climb" },
    frames = 900,
    bot = bots.climb({
        { 13, 42 },
        { 7, 38 },
        { 13, 34 },
        { 7, 30 },
        { 13, 26 },
        { 7, 22 },
        { 13, 18 },
        { 19, 14 },
        { 27, 14 },
    }, function(s)
        return s.checkpoint >= 1
    end),
    check = function(s)
        local ok, msg = bots.noHits(s)
        if ok == false then
            return ok, msg
        end
        return bots.onScreen(s)
    end,
    expect = function(s)
        return s.checkpoint == 1 and s.camY < 40,
            ("checkpoint %d at %d,%d, camera y %d"):format(s.checkpoint, s.x, s.y, s.camY)
    end,
})
