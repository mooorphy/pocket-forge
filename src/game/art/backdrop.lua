-- The backdrop: a static night sky and three seamless parallax layers (a
-- far tree line in violet mist, mid trunks in teal, near dark trunks with
-- hanging moss). Everything stays in low values so the play plane reads
-- on top. Pure: colour grids out; positions come from a fixed seed.
local engineConfig = require("src.config")
local P = require("src.game.palette")
local D = require("src.core.dither")
local rng = require("src.core.rng")
local Grid = require("src.game.art.grid")

local floor, sin, pi = math.floor, math.sin, math.pi
local VW, VH = engineConfig.VW, engineConfig.VH

local backdrop = {}

backdrop.LAYER_W = 512 -- seamless width of every parallax layer
-- Layers back to front: grid name, scroll factor, top edge on screen.
backdrop.LAYERS = {
    { name = "far", parallax = 0.2, y = 46 },
    { name = "mid", parallax = 0.4, y = 0 },
    { name = "near", parallax = 0.65, y = 0 },
}

local W = backdrop.LAYER_W

-- A sine that repeats exactly over the layer width.
local function wave(x, cycles, phase)
    return sin(2 * pi * cycles * x / W + phase)
end

local function sky()
    local g = Grid.new(VW, VH)
    local stops = { P.sky1, P.sky2, P.sky3, P.sky4 }
    for y = 0, VH - 1 do
        local t = math.min(1, y / 120) * (#stops - 1)
        local i = math.min(#stops - 1, floor(t) + 1)
        local f = math.max(0, (t - (i - 1) - 0.65) / 0.35)
        for x = 0, VW - 1 do
            local col = stops[i]
            if i < #stops and D.on(x, y, f) then
                col = stops[i + 1]
            end
            Grid.set(g, x, y, col)
        end
    end
    local rnd = rng.mulberry32(41)
    for _ = 1, 46 do
        local x, y, r = floor(rnd() * VW), floor(rnd() * 90), rnd()
        Grid.set(g, x, y, r > 0.85 and P.star or P.far3)
        if r > 0.96 then
            Grid.set(g, x, y, P.starBright)
            Grid.set(g, x - 1, y, P.far3)
            Grid.set(g, x + 1, y, P.far3)
            Grid.set(g, x, y - 1, P.far3)
            Grid.set(g, x, y + 1, P.far3)
        end
    end
    return g
end

-- Distant tree line: conifers in tiers on a rolling ridge, lit rims on the
-- left of each crown, violet mist rising from the bottom.
local function far()
    local H = VH - backdrop.LAYERS[1].y
    local g = Grid.new(W, H, true)
    local solid = {}
    local function fill(x, y)
        if y >= 0 and y < H then
            solid[y * W + x % W] = true
        end
    end
    local ridge = {}
    for x = 0, W - 1 do
        ridge[x] = 60 + 6 * wave(x, 2, 1.3) + 3 * wave(x, 5, 0.4)
        for y = floor(ridge[x]), H - 1 do
            fill(x, y)
        end
    end
    local rnd = rng.mulberry32(17)
    local TIER = 6
    for _ = 1, 46 do
        local cx = floor(rnd() * W)
        local h = 16 + floor(rnd() * 30)
        local hw = h / 3.4
        local base = floor(ridge[cx]) + 2
        for i = 0, h do
            -- Each tier widens from narrow to full, so the edge is jagged.
            local t = i / h
            local step = (i % TIER) / (TIER - 1)
            local half = floor(hw * t * (0.55 + 0.45 * step) + 0.5)
            for dx = -half, half do
                fill(cx + dx, base - h + i)
            end
        end
    end
    for y = 0, H - 1 do
        for x = 0, W - 1 do
            if solid[y * W + x] then
                local col = P.far1
                local edge = not solid[y * W + (x - 1) % W]
                    or (y > 0 and not solid[(y - 1) * W + x])
                if edge then
                    col = P.far2
                end
                local mist = (y - (H - 44)) / 50
                if D.on(x, y, mist) then
                    col = P.far2
                end
                if D.on(x + 1, y + 2, mist - 0.45) then
                    col = P.far3
                end
                Grid.set(g, x, y, col)
            end
        end
    end
    return g
end

-- One trunk from the top of the layer to the bottom: lit left edge, shaded
-- right edge, bark streaks, a flared base.
local function trunk(g, cx, w, tones, rnd)
    local dark, mid, light = tones[1], tones[2], tones[3]
    local H = g.h
    local lean = (rnd() - 0.5) * 6
    for y = 0, H - 1 do
        local flare = math.max(0, y - (H - 14)) / 3
        local x0 = floor(cx + lean * (1 - y / H) - w / 2 - flare)
        local x1 = floor(cx + lean * (1 - y / H) + w / 2 + flare)
        for x = x0, x1 do
            local col = mid
            if x <= x0 + 1 then
                col = light
            elseif x >= x1 - 1 then
                col = dark
            elseif D.hash(x % W, floor(y / 5)) < 0.18 then
                col = dark
            end
            Grid.set(g, x, y, col)
        end
    end
end

-- A branch off a trunk: a thick line rising away from it.
local function limb(g, x, y, dir, len, col)
    for i = 0, len do
        local yy = y - floor(i * 0.6)
        Grid.set(g, x + i * dir, yy, col)
        Grid.set(g, x + i * dir, yy + 1, col)
    end
end

-- Mid layer: teal trunks with canopy masses above and bushes below.
local function mid()
    local g = Grid.new(W, VH, true)
    local rnd = rng.mulberry32(23)
    local tones = { P.mid1, P.mid2, P.mid3 }
    for i = 0, 8 do
        local cx = floor(i * W / 9 + rnd() * 30)
        local w = 5 + floor(rnd() * 5)
        trunk(g, cx, w, tones, rnd)
        local dir = rnd() < 0.5 and -1 or 1
        limb(g, cx + dir * floor(w / 2), 40 + floor(rnd() * 40), dir, 8 + floor(rnd() * 8), P.mid2)
    end
    for x = 0, W - 1 do
        local canopy = 16 + 8 * wave(x, 7, 0.8) + 5 * wave(x, 13, 2.1)
        for y = 0, floor(canopy) do
            local col = y > canopy - 3 and P.mid2 or P.mid1
            if D.on(x, y, (y - canopy + 6) / 6) then
                col = P.mid2
            end
            Grid.set(g, x, y, col)
        end
        local bush = VH - 12 - 6 * math.abs(wave(x, 11, 0.3))
        for y = floor(bush), VH - 1 do
            Grid.set(g, x, y, y < bush + 2 and P.mid2 or P.mid1)
        end
    end
    return g
end

-- Near layer: few wide dark trunks with hanging moss strands, ferns at the
-- bottom. Sparse so the play area stays readable.
local function near()
    local g = Grid.new(W, VH, true)
    local rnd = rng.mulberry32(29)
    local tones = { P.near1, P.near2, P.near3 }
    for i = 0, 3 do
        local cx = floor(i * W / 4 + 40 + rnd() * 60)
        trunk(g, cx, 12 + floor(rnd() * 8), tones, rnd)
    end
    for _ = 1, 22 do
        local x, len = floor(rnd() * W), 10 + floor(rnd() * 34)
        for y = 0, len do
            local sway = floor(sin(y / 6 + x) + 0.5)
            Grid.set(g, x + sway, y, y > len - 3 and P.near3 or P.near2)
        end
    end
    for x = 0, W - 1 do
        local h = 5 + 4 * math.abs(wave(x, 23, 0.9)) + 3 * wave(x, 9, 1.7)
        for y = VH - floor(h), VH - 1 do
            Grid.set(g, x, y, P.near1)
        end
    end
    return g
end

-- Every backdrop piece as { name, grid }.
function backdrop.entries()
    return {
        { name = "near", grid = near() },
        { name = "mid", grid = mid() },
        { name = "far", grid = far() },
        { name = "sky", grid = sky() },
    }
end

return backdrop
