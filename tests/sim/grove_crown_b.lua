-- Level 3's crown B: from trunk 4 up the leaf lift, a dash through the
-- shade over the gap, a crawl under the low shade, over the crumbling
-- twigs, the jump plus dash onto the cache ledge, and down to trunk 6 left
-- of the stub. Every crown B mote (the 4 cache motes among them), no hit.
local dsl = require("src.core.sim_dsl")
local bots = require("tests.sim.lib.bots")

local T = 8
local LIFT = 6 -- crown B's leaf lift in the snapshot's plats
local CRUMBLES = { 7, 8 }
local MOTES = 18

local fell = {}

local function onFloor(tx, row)
    return function(s)
        return s.x >= tx * T and s.y + s.h == row * T
    end
end

return dsl.scenario({
    opts = { level = "grove", at = 164, row = 30 },
    frames = 850,
    bot = bots.chain({
        {
            bots.ride({
                plat = LIFT,
                wait = 164,
                hop = true,
                board = { x = 166 * T, y = 35 * T },
                leave = { x = 166 * T, y = 20 * T },
                to = 170,
            }),
            done = onFloor(169, 20),
        },
        {
            bots.pitShade({
                mode = "dash",
                wait = 174,
                edgeTx = 177,
                to = 182,
                go = function(_, s)
                    for _, e in ipairs(s.enemies) do
                        if e.kind == "shade" and e.y < 18 * T and math.abs(e.x - 178 * T) <= 32 then
                            return e.x >= 179 * T
                        end
                    end
                    return true
                end,
            }),
            done = onFloor(182, 20),
        },
        {
            bots.route({
                duck = { { 182, 190 } },
                jumps = {
                    { 196, hold = 1, early = 5 },
                    { 200, hold = 1, early = 5 },
                    { 204, hold = 1, early = 5 },
                    { 213, dash = true },
                },
            }),
            done = function(s)
                return s.y + s.h == 17 * T
            end,
        },
        {
            function(_, _, t)
                t.down("right")
            end,
            done = function(s)
                return s.x >= 226 * T - 7
            end,
        },
        {
            function(s, _, t)
                if s.y + s.h < 36 * T then
                    t.down("left")
                end
            end,
        },
    }),
    check = function(s)
        for _, i in ipairs(CRUMBLES) do
            fell[i] = fell[i] or s.plats[i].state == "fall"
        end
        return bots.noHits(s)
    end,
    expect = function(s)
        local nFell = bots.count(fell, CRUMBLES)
        local ok = s.y + s.h == 36 * T and s.motes == MOTES and nFell == #CRUMBLES
        return ok,
            ("feet row %d, motes %d, %d crumbles fell"):format((s.y + s.h) / T, s.motes, nFell)
    end,
})
