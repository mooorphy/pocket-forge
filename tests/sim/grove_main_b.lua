-- Level 3's main path from lantern 1 to lantern 2 over the trunk tops: a
-- dash through the shade over the 6-tile chasm, the leaf ferry, past the
-- pods under the bough, the crumbling bridge, the crawler on trunk 4
-- (stomped), a dash through the shade over the 11-tile chasm, under the
-- low shade on trunk 5, without a hit.
local dsl = require("src.core.sim_dsl")
local bots = require("tests.sim.lib.bots")

local T = 8
local FERRY = 3 -- the ferry leaf in the snapshot's plats

local function onFloor(tx, row)
    return function(s)
        return s.x >= tx * T and s.y + s.h == row * T
    end
end

-- The shade patrolling around column home at the trunk tops' height (the
-- crown's shades fly far above).
local function lowShadeAt(s, home)
    for _, e in ipairs(s.enemies) do
        if e.kind == "shade" and e.y > 28 * T and math.abs(e.x - home * T) <= 32 then
            return e
        end
    end
end

-- Over the chasm right of edgeTx - 1 with a dash through its shade
-- (homed at column home), once that shade is on the far side.
local function dashOver(wait, edgeTx, to, home)
    return bots.pitShade({
        mode = "dash",
        wait = wait,
        edgeTx = edgeTx,
        to = to,
        go = function(_, s)
            local e = lowShadeAt(s, home)
            return not e or e.x >= (home + 1) * T
        end,
    })
end

return dsl.scenario({
    opts = { level = "grove", checkpoint = 1 },
    frames = 1700,
    bot = bots.chain({
        { dashOver(92, 96, 105, 98), done = onFloor(104, 36) },
        {
            bots.ride({
                plat = FERRY,
                wait = 116,
                board = { x = 118 * T, y = 36 * T },
                leave = { x = 129 * T, y = 36 * T },
                to = 133,
            }),
            done = onFloor(132, 36),
        },
        {
            bots.waitPods(function(s)
                return s.x >= 143 * T
            end),
            done = onFloor(143, 36),
        },
        {
            bots.route({
                jumps = {
                    { 148, hold = 6 },
                    { 153, hold = 6 },
                    { 159, hold = 6 },
                    { 163, hold = 6 },
                },
                hop = 30,
            }),
            done = function(s)
                return s.x >= 176 * T and s.y + s.h == 36 * T
            end,
        },
        {
            -- The chasm needs the dash anyway: dash at the apex once the
            -- shade is on the far side.
            bots.waitThen(178, function(s)
                local e = lowShadeAt(s, 187)
                return not e or e.x >= 188 * T
            end, bots.route({ jumps = { { 182, dash = true } } })),
            done = onFloor(194, 36),
        },
        {
            bots.route({
                duck = { { 194, 201 } },
                jumps = { { 205 } },
                stop = function(s)
                    return s.checkpoint >= 2
                end,
            }),
        },
    }),
    check = bots.noHits,
    expect = function(s)
        return s.checkpoint == 2, ("checkpoint %d at x %d"):format(s.checkpoint, s.x)
    end,
})
