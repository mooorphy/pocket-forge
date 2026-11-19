-- Light halos: discs in bands of the light ramp with a short dithered seam
-- between bands, drawn at partial alpha (glow.ALPHA) so they tint what is
-- behind them. Plain alpha blending, so they batch with the rest of the
-- atlas. A faint cool halo follows the creature.
local P = require("src.game.palette")
local D = require("src.core.dither")
local Grid = require("src.game.art.grid")

local glow = {}

glow.ALPHA = 0.3

-- name -> outer radius in px and the band colours from the outside in;
-- every band is a fraction of the radius.
glow.KINDS = {
    small = { r = 6, bands = { P.light1, P.light2 } },
    lantern = { r = 15, bands = { P.light1, P.light2, P.light3 } },
    great = { r = 26, bands = { P.light1, P.light2, P.light3 } },
    cool = { r = 9, bands = { P.accent1, P.accent2 } },
    leaf = { r = 10, bands = { P.moss1, P.moss2 } },
}
glow.FRAMES = 2 -- the second frame is one pixel wider (flicker)

function glow.name(kind, frame)
    return ("glow_%s_%d"):format(kind, frame)
end

local SEAM = 1.5 -- px of dither between two bands

local function halo(k, grow)
    local r = k.r + grow
    local size = 2 * (k.r + 1) + 1
    local c = (size - 1) / 2
    local g = Grid.new(size, size)
    local n = #k.bands
    for y = 0, size - 1 do
        for x = 0, size - 1 do
            local d = math.sqrt((x - c) ^ 2 + (y - c) ^ 2)
            -- Band i covers radii up to r * (1 - (i - 1) / (n + 0.5)).
            local col = false
            for i = 1, n do
                local edge = r * (1 - (i - 1) / (n + 0.5))
                local v = (edge - d) / SEAM + 0.5
                if v >= 1 or (v > 0 and D.on(x, y, v)) then
                    col = k.bands[i]
                end
            end
            Grid.set(g, x, y, col)
        end
    end
    return g
end

function glow.entries()
    local list = {}
    for _, kind in ipairs({ "small", "lantern", "great", "cool", "leaf" }) do
        for f = 1, glow.FRAMES do
            list[#list + 1] = { name = glow.name(kind, f), grid = halo(glow.KINDS[kind], f - 1) }
        end
    end
    return list
end

return glow
