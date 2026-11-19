-- Running straight across the bridge of crumbling branches keeps the fox
-- dry: each piece only falls 0.4 s after the landing, behind the fox.
local dsl = require("src.core.sim_dsl")
local bots = require("tests.sim.lib.bots")

local T = 8
local BRIDGE = { 3, 4, 5, 6 } -- the bridge pieces in the snapshot's plats

local fell = {}

return dsl.scenario({
    opts = { level = "test", checkpoint = 6 },
    frames = 240,
    bot = bots.climb({ { 172, 16 } }),
    check = function(s)
        for _, i in ipairs(BRIDGE) do
            fell[i] = fell[i] or s.plats[i].state == "fall"
        end
        return bots.noHits(s)
    end,
    expect = function(s)
        local n = 0
        for _, i in ipairs(BRIDGE) do
            n = n + (fell[i] and 1 or 0)
        end
        local ok = s.x >= 171 * T and s.y + s.h == 16 * T and n == #BRIDGE
        return ok, ("at %d,%d, %d pieces fell"):format(s.x, s.y, n)
    end,
})
