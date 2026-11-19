-- The backdrop: a night sky and three seamless parallax layers (a far tree
-- line in violet mist, mid trunks in teal, near dark trunks with hanging
-- moss). Everything stays in low values so the play plane reads on top.
-- Pure: colour grids out; positions come from a fixed seed.
--
-- Levels can be taller than the screen, so the layers scroll vertically
-- too. The sky is taller than the screen and shows its starry top at the
-- level top. The far tree line stands on the level bottom. The trunk
-- layers are cut in three: a strip of straight trunks that tiles
-- vertically, a band at the level top (canopy, moss) and one at the level
-- bottom (trunk bases, bushes, ferns). In a level one screen high all
-- pieces line up into the single picture they replace.
local engineConfig = require("src.config")
local P = require("src.game.palette")
local D = require("src.core.dither")
local rng = require("src.core.rng")
local Grid = require("src.game.art.grid")

local floor, sin, pi = math.floor, math.sin, math.pi
local VW, VH = engineConfig.VW, engineConfig.VH

local backdrop = {}

backdrop.LAYER_W = 512 -- seamless width of every parallax layer
backdrop.STRIP_H = 100 -- height of the vertically tiling trunk strips
backdrop.SKY_H = VH + 80 -- the extra rows above are the level top's sky
-- The far tree line: scroll factor, top edge on screen at the level bottom.
backdrop.FAR = { name = "far", parallax = 0.2, y = 46 }
-- Trunk layers back to front: scroll factor, heights of the top and bottom
-- bands. Pieces: <name>_strip, <name>_top, <name>_bottom.
backdrop.LAYERS = {
    { name = "mid", parallax = 0.4, topH = 30, bottomH = 18 },
    { name = "near", parallax = 0.65, topH = 44, bottomH = 14 },
}

local W = backdrop.LAYER_W
local STRIP_H = backdrop.STRIP_H
local MID, NEAR = backdrop.LAYERS[1], backdrop.LAYERS[2]
local FLARE = 14 -- rows above the level bottom where the trunks widen

-- A sine that repeats exactly over the layer width.
local function wave(x, cycles, phase)
    return sin(2 * pi * cycles * x / W + phase)
end

local function sky()
    local extra = backdrop.SKY_H - VH
    local g = Grid.new(VW, backdrop.SKY_H)
    local stops = { P.sky1, P.sky2, P.sky3, P.sky4 }
    for gy = 0, backdrop.SKY_H - 1 do
        local y = math.max(0, gy - extra)
        local t = math.min(1, y / 120) * (#stops - 1)
        local i = math.min(#stops - 1, floor(t) + 1)
        local f = math.max(0, (t - (i - 1) - 0.65) / 0.35)
        for x = 0, VW - 1 do
            local col = stops[i]
            if i < #stops and D.on(x, y, f) then
                col = stops[i + 1]
            end
            Grid.set(g, x, gy, col)
        end
    end
    local function stars(seed, count, y0, h)
        local rnd = rng.mulberry32(seed)
        for _ = 1, count do
            local x, y, r = floor(rnd() * VW), y0 + floor(rnd() * h), rnd()
            Grid.set(g, x, y, r > 0.85 and P.star or P.far3)
            if r > 0.96 then
                Grid.set(g, x, y, P.starBright)
                Grid.set(g, x - 1, y, P.far3)
                Grid.set(g, x + 1, y, P.far3)
                Grid.set(g, x, y - 1, P.far3)
                Grid.set(g, x, y + 1, P.far3)
            end
        end
    end
    stars(41, 46, extra, 90)
    stars(43, 40, 0, extra)
    return g
end

-- Distant tree line: conifers in tiers on a rolling ridge, lit rims on the
-- left of each crown, violet mist rising from the bottom.
local function far()
    local H = VH - backdrop.FAR.y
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

-- One row of a straight trunk at grid row gy: lit left edge, shaded right
-- edge, bark streaks every 5 rows of y (STRIP_H is a multiple, so the
-- strip tiles), widened by `flare` px on each side.
local function trunkRow(g, t, tones, y, gy, flare)
    local x0 = floor(t.cx - t.w / 2 - flare)
    local x1 = floor(t.cx + t.w / 2 + flare)
    for x = x0, x1 do
        local col = tones[2]
        if x <= x0 + 1 then
            col = tones[3]
        elseif x >= x1 - 1 then
            col = tones[1]
        elseif D.hash(x % W, floor(y / 5)) < 0.18 then
            col = tones[1]
        end
        Grid.set(g, x, gy, col)
    end
end

-- The trunk bases in a bottom band of height h: the last FLARE rows widen.
local function trunkBases(g, trunks, tones, h)
    for _, t in ipairs(trunks) do
        for gy = 0, h - 1 do
            local y = VH - h + gy
            trunkRow(g, t, tones, y, gy, math.max(0, y - (VH - FLARE)) / 3)
        end
    end
end

local function trunkStrip(trunks, tones, limbs)
    local g = Grid.new(W, STRIP_H, true)
    for _, t in ipairs(trunks) do
        for y = 0, STRIP_H - 1 do
            trunkRow(g, t, tones, y, y, 0)
        end
        if limbs then
            -- A branch off the trunk: a thick line rising away from it.
            local x = t.cx + t.dir * floor(t.w / 2)
            for i = 0, t.limbLen do
                local yy = t.limbY - floor(i * 0.6)
                Grid.set(g, x + i * t.dir, yy, P.mid2)
                Grid.set(g, x + i * t.dir, yy + 1, P.mid2)
            end
        end
    end
    return g
end

-- Mid layer: teal trunks with limbs, canopy masses at the level top and
-- bushes at the bottom.
local function midTrunks()
    local rnd = rng.mulberry32(23)
    local list = {}
    for i = 0, 8 do
        local t = { cx = floor(i * W / 9 + rnd() * 30), w = 5 + floor(rnd() * 5) }
        rnd() -- the trunks leaned once; the draw keeps their positions
        t.dir = rnd() < 0.5 and -1 or 1
        t.limbY = 40 + floor(rnd() * 40)
        t.limbLen = 8 + floor(rnd() * 8)
        list[#list + 1] = t
    end
    return list
end

local function midTop()
    local g = Grid.new(W, MID.topH, true)
    for x = 0, W - 1 do
        local canopy = 16 + 8 * wave(x, 7, 0.8) + 5 * wave(x, 13, 2.1)
        for y = 0, floor(canopy) do
            local col = y > canopy - 3 and P.mid2 or P.mid1
            if D.on(x, y, (y - canopy + 6) / 6) then
                col = P.mid2
            end
            Grid.set(g, x, y, col)
        end
    end
    return g
end

local function midBottom(trunks, tones)
    local h = MID.bottomH
    local g = Grid.new(W, h, true)
    trunkBases(g, trunks, tones, h)
    for x = 0, W - 1 do
        local bush = VH - 12 - 6 * math.abs(wave(x, 11, 0.3))
        for y = floor(bush), VH - 1 do
            Grid.set(g, x, y - (VH - h), y < bush + 2 and P.mid2 or P.mid1)
        end
    end
    return g
end

-- Near layer: few wide dark trunks with hanging moss strands at the level
-- top, ferns at the bottom. Sparse so the play area stays readable.
local function nearTrunks(rnd)
    local list = {}
    for i = 0, 3 do
        local t = { cx = floor(i * W / 4 + 40 + rnd() * 60) }
        t.w = 12 + floor(rnd() * 8)
        rnd() -- the trunks leaned once; the draw keeps the moss positions
        list[#list + 1] = t
    end
    return list
end

local function nearTop(rnd)
    local g = Grid.new(W, NEAR.topH, true)
    for _ = 1, 22 do
        local x, len = floor(rnd() * W), 10 + floor(rnd() * 34)
        for y = 0, len do
            local sway = floor(sin(y / 6 + x) + 0.5)
            Grid.set(g, x + sway, y, y > len - 3 and P.near3 or P.near2)
        end
    end
    return g
end

local function nearBottom(trunks, tones)
    local h = NEAR.bottomH
    local g = Grid.new(W, h, true)
    trunkBases(g, trunks, tones, h)
    for x = 0, W - 1 do
        local fern = 5 + 4 * math.abs(wave(x, 23, 0.9)) + 3 * wave(x, 9, 1.7)
        for y = VH - floor(fern), VH - 1 do
            Grid.set(g, x, y - (VH - h), P.near1)
        end
    end
    return g
end

-- Every backdrop piece as { name, grid }.
function backdrop.entries()
    local midTones = { P.mid1, P.mid2, P.mid3 }
    local nearTones = { P.near1, P.near2, P.near3 }
    local mids = midTrunks()
    local rnd = rng.mulberry32(29)
    local nears = nearTrunks(rnd)
    return {
        { name = "near_strip", grid = trunkStrip(nears, nearTones, false) },
        { name = "near_top", grid = nearTop(rnd) },
        { name = "near_bottom", grid = nearBottom(nears, nearTones) },
        { name = "mid_strip", grid = trunkStrip(mids, midTones, true) },
        { name = "mid_top", grid = midTop() },
        { name = "mid_bottom", grid = midBottom(mids, midTones) },
        { name = "far", grid = far() },
        { name = "sky", grid = sky() },
    }
end

return backdrop
