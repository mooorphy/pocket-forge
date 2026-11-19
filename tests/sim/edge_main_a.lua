-- Level 1's main path from the start to lantern 1: steps, two pits, the
-- stub, the crawler (stomped), and the thorns with the shade above them,
-- jumped once the shade drifts right, without a hit.
local dsl = require("src.core.sim_dsl")
local bots = require("tests.sim.lib.bots")

local T = 8
local prevX

-- The shade over the thorns is on the right half of its patrol, heading right.
local function shadeAway(s)
    local e = bots.enemyNear(s, "shade", 91, 40)
    local going = e and prevX and e.x > prevX and e.x >= 91 * T + 8
    prevX = e and e.x
    return not e or going
end

return dsl.scenario({
    opts = { level = "edge" },
    frames = 1200,
    bot = bots.chain({
        {
            bots.route({ jumps = { { 18 }, { 26 }, { 34 }, { 49 }, { 76 } } }),
            done = function(s)
                return s.x >= 78 * T
            end,
        },
        {
            bots.waitThen(78, function(s)
                local e = bots.enemyNear(s, "crawler", 82, 24)
                return e and e.x < 82 * T
            end, bots.route({ hop = 30 })),
            done = function(s)
                return s.defeated >= 1
            end,
        },
        {
            bots.waitThen(
                87,
                shadeAway,
                bots.route({
                    jumps = { { 91, early = 8 } },
                    stop = function(s)
                        return s.checkpoint >= 1
                    end,
                })
            ),
        },
    }),
    check = bots.noHits,
    expect = function(s)
        return s.checkpoint == 1, ("checkpoint %d at x %d"):format(s.checkpoint, s.x)
    end,
})
