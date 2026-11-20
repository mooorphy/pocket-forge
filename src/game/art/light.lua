-- Atmosphere art: the stepped light pools for the light map (opaque discs
-- in the LAMP / COLD / GLADE ramps, drawn with "lighten" into the night)
-- and the ambient particles (fireflies, spores, falling leaves). Pure:
-- colour grids out.
local config = require("src.game.config")
local P = require("src.game.palette")
local D = require("src.core.dither")
local Grid = require("src.game.art.grid")

local sqrt = math.sqrt

local light = {}

-- Concentric bands of a ramp, outermost first, with a dithered seam.
local function pool(r, ramp)
    local size = 2 * r + 1
    local g = Grid.new(size, size)
    local n, seam = #ramp, config.light.seam
    for y = 0, size - 1 do
        for x = 0, size - 1 do
            local d = sqrt((x - r) ^ 2 + (y - r) ^ 2)
            local col = false
            for i = 1, n do
                local edge = r * (1 - (i - 1) / (n + 0.5))
                local v = (edge - d) / seam + 0.5
                if v >= 1 or (v > 0 and D.on(x, y, v)) then
                    col = ramp[i]
                end
            end
            Grid.set(g, x, y, col)
        end
    end
    return g
end

local function firefly(lit)
    if not lit then
        local g = Grid.new(1, 1)
        Grid.set(g, 0, 0, P.moss3)
        return g
    end
    local g = Grid.new(3, 3)
    Grid.set(g, 1, 0, P.moss4)
    Grid.set(g, 0, 1, P.moss4)
    Grid.set(g, 2, 1, P.moss4)
    Grid.set(g, 1, 2, P.moss4)
    Grid.set(g, 1, 1, P.light4)
    return g
end

local function spore()
    local g = Grid.new(1, 1)
    Grid.set(g, 0, 0, P.dim)
    return g
end

-- A falling leaf, tilted one way (frame 1) or the other (2).
local function leafBit(frame)
    local g = Grid.new(3, 2)
    local a, b = frame == 1 and 0 or 2, frame == 1 and 2 or 0
    Grid.set(g, a, 0, P.moss3)
    Grid.set(g, 1, 0, P.moss2)
    Grid.set(g, 1, 1, P.moss2)
    Grid.set(g, b, 1, P.moss1)
    return g
end

function light.name(kind)
    return "light_" .. kind
end

function light.entries()
    local list = {}
    local pools = config.light.pools
    for _, kind in ipairs({
        "lantern",
        "great",
        "ember",
        "mote",
        "firefly",
        "leaf",
        "creature",
        "core",
        "safe",
        "creatureDark",
    }) do
        local p = pools[kind]
        list[#list + 1] = { name = light.name(kind), grid = pool(p.r, P[p.ramp]) }
    end
    list[#list + 1] = { name = "firefly_1", grid = firefly(false) }
    list[#list + 1] = { name = "firefly_2", grid = firefly(true) }
    list[#list + 1] = { name = "spore", grid = spore() }
    list[#list + 1] = { name = "leafbit_1", grid = leafBit(1) }
    list[#list + 1] = { name = "leafbit_2", grid = leafBit(2) }
    return list
end

return light
