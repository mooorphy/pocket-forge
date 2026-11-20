-- Tile art (8x8): ground by its open sides and depth below the surface,
-- branch platforms, thorns and small decoration that sits in the air tile
-- above the ground or below an overhang. Pure: colour grids out.
local bit = require("bit")
local config = require("src.game.config")
local P = require("src.game.palette")
local D = require("src.core.dither")
local SpriteKit = require("src.core.sprite_kit")
local Grid = require("src.game.art.grid")

local band = bit.band
local floor = math.floor
local T = config.T

local tiles = {}

-- Open-side bits of a ground tile: no solid tile on that side.
tiles.TOP, tiles.LEFT, tiles.RIGHT, tiles.BOTTOM = 1, 2, 4, 8
tiles.VARIANTS = 2
tiles.MAX_DEPTH = 3 -- tiles this many rows below the surface or deeper look alike
tiles.DECO = { "tuft", "tuft2", "fern", "shroom", "pebble" }
tiles.HANGING = { "roots", "roots2" }

-- open: mask of open sides; depth: rows below the surface (0 with TOP);
-- light: the lighter earth for caves, where ceilings and walls must stand
-- out from a dark back wall.
function tiles.groundName(open, depth, variant, light)
    return ("ground_%d_%d_%d%s"):format(open, depth, variant, light and "_light" or "")
end

local function ground(open, depth, variant, light)
    local g = Grid.new(T, T)
    local top, left = band(open, tiles.TOP) > 0, band(open, tiles.LEFT) > 0
    local right, bottom = band(open, tiles.RIGHT) > 0, band(open, tiles.BOTTOM) > 0
    local seed = variant * 53 + 11
    for ly = 0, T - 1 do
        for lx = 0, T - 1 do
            local wx, wy = lx + seed, ly + depth * T
            local h = D.hash(wx, wy)
            local col = P.soil2
            if D.hash(floor(wx / 2) + 5, floor(wy / 2)) < 0.12 then
                col = (lx % 2 == 0 and ly % 2 == 0) and P.soil4 or P.soil3
            elseif h > 0.94 then
                col = P.soil1
            end
            local below = depth * T + ly
            if D.on(lx, wy, (below - 6) / 18) then
                col = P.shift(col, -1)
            end
            if D.on(lx + 2, wy + 1, (below - 16) / 14) then
                col = P.shift(col, -1)
            end
            if light then
                col = P.shift(col, 1)
            end
            if top then
                local drip = 3 + floor(D.hash(wx, 97) * 3)
                if ly == 0 then
                    col = D.hash(wx, 1) < 0.35 and P.moss4 or P.moss3
                elseif ly == 1 then
                    col = D.hash(wx, 2) < 0.3 and P.moss3 or P.moss2
                elseif ly < drip then
                    col = P.moss1
                end
            end
            if left and lx == 0 then
                col = (top and ly < 4) and P.moss2 or P.soil3
            elseif right and lx == T - 1 then
                col = (top and ly < 3) and P.moss1 or P.soil1
            end
            if bottom and ly == T - 1 then
                col = P.soil1
            end
            local cornerX = (lx == 0 and left) or (lx == T - 1 and right)
            if cornerX and ((ly == 0 and top) or (ly == T - 1 and bottom)) then
                col = false
            end
            Grid.set(g, lx, ly, col)
        end
    end
    return g
end

-- Bark for the inside of a giant trunk (below its grassy top): vertical
-- grain that repeats down a column, so a column keeps its variant all the
-- way down; a light rim on an open left side, a dark one on the right
-- (light from the top left); moss specks in the first row under the top;
-- a knot now and then.
tiles.BARK_VARIANTS = 4

-- Bands across a trunk for its round shading: 1 the dark right side, 2 the
-- middle, 3 the lit left side.
tiles.BARK_SHADES = 3

-- open: LEFT and RIGHT bits; depth 1 (right under the top) or 2 (deeper);
-- shade: the band across the trunk; knot: a knot instead of plain grain.
function tiles.barkName(open, variant, depth, shade, knot)
    local sides = band(open, tiles.LEFT + tiles.RIGHT)
    return ("bark_%d_%d_%d_%d%s"):format(sides, variant, depth, shade, knot and "_knot" or "")
end

local function bark(open, variant, depth, shade, knot)
    local g = Grid.new(T, T)
    local left, right = band(open, tiles.LEFT) > 0, band(open, tiles.RIGHT) > 0
    for ly = 0, T - 1 do
        for lx = 0, T - 1 do
            -- Cracks run down whole columns, wobbling a pixel now and then;
            -- the pixel left of a crack catches the light. The side bands
            -- mix a darker or lighter tone into the plain bark.
            local wob = D.hash(variant * 5 + ly, 41) < 0.25 and 1 or 0
            local function crack(x)
                return D.hash((x - wob) % T + variant * 17, 23) < 0.16
            end
            local checker = (lx + ly) % 2 == 0
            local col = P.bark2
            if shade == 1 and checker then
                col = P.bark1
            elseif shade == 3 and checker then
                col = P.bark3
            end
            if crack(lx) then
                col = P.bark1
            elseif crack(lx + 1) then
                col = P.bark3
            elseif D.hash(lx + variant * 9, ly + 61) > 0.93 then
                col = P.bark3
            end
            if knot then
                local dx, dy = lx - 3.5, ly - 4
                local r = dx * dx + dy * dy * 1.6
                if r < 3 then
                    col = P.bark1
                elseif r < 7 then
                    col = (dx < 0 and dy < 0) and P.bark4 or P.bark3
                end
            end
            if
                depth == 1
                and ly < 2
                and D.hash(lx + variant * 3, ly + 7) < (ly == 0 and 0.5 or 0.2)
            then
                col = ly == 0 and P.moss2 or P.moss1
            end
            if left and lx == 0 then
                col = P.bark4
            elseif left and lx == 1 and col == P.bark2 then
                col = P.bark3
            elseif right and lx == T - 1 then
                col = P.bark1
            end
            Grid.set(g, lx, ly, col)
        end
    end
    return g
end

-- Branch, one-way platform: kind "l", "m", "r" (ends and middle) or "s"
-- (a single tile).
local function branch(kind)
    local g = Grid.new(T, T)
    local capL, capR = kind == "l" or kind == "s", kind == "r" or kind == "s"
    local salt = kind:byte()
    for lx = 0, T - 1 do
        -- Underside sags by a pixel here and there; ends taper.
        local depth = 3 + (D.hash(lx, salt) < 0.35 and 1 or 0)
        local edge = (lx == 0 and capL) or (lx == T - 1 and capR)
        if edge then
            depth = 2
        end
        for ly = 0, depth - 1 do
            local col = ly == 0 and (D.hash(lx + 3, salt) < 0.45 and P.bark4 or P.bark3)
                or (ly == depth - 1 and P.bark1 or P.bark2)
            if edge and ly == 0 then
                col = P.bark3
            end
            Grid.set(g, lx, ly, col)
        end
        if not edge and D.hash(lx, salt + 9) < 0.15 then
            Grid.set(g, lx, 0, P.moss3)
        end
    end
    -- Leaves hanging under the middle pieces.
    if kind == "m" then
        Grid.set(g, 2, 4, P.moss2)
        Grid.set(g, 2, 5, P.moss1)
        Grid.set(g, 6, 4, P.moss1)
    end
    return g
end

-- Crumbling branch: the branch gone dry, no moss or leaves, its top pale
-- and split by cracks.
local function crumble(kind)
    local g = branch(kind)
    for y = 0, T - 1 do
        for x = 0, T - 1 do
            local c = Grid.get(g, x, y)
            if y >= 4 then
                Grid.set(g, x, y, false)
            elseif y == 0 and c then
                Grid.set(g, x, y, P.bark4)
            elseif y == 1 and c then
                Grid.set(g, x, y, D.hash(x, kind:byte() + 21) < 0.5 and P.bark4 or P.bark3)
            elseif c == P.moss3 then
                Grid.set(g, x, y, P.bark3)
            end
        end
    end
    for _, crack in ipairs({ { 2, 0 }, { 2, 1 }, { 3, 2 }, { 6, 0 }, { 5, 1 } }) do
        Grid.set(g, crack[1], crack[2], P.bark1)
    end
    return g
end

local thornKit = {
    materials = {
        vine = { P.hazard1, P.hazard2, P.hazard3 },
        tip = P.hazard4,
    },
    outline = { vine = P.shadow1, tip = P.hazard1 },
    ink = P.ink,
}

-- Bramble: a thick base, stems up to the top of the tile, pale spikes
-- pointing out and up.
local function thorn(variant)
    return SpriteKit.render(T, T, thornKit, function(a)
        a.rect(0, 6, T, 2, "vine")
        if variant == 1 then
            a.line(1, 6, 2, 1, "vine", 2)
            a.line(5, 6, 5, 2, "vine", 2)
            a.set(1, 0, "tip")
            a.set(0, 3, "tip")
            a.set(4, 3, "tip")
            a.set(6, 1, "tip")
            a.set(7, 4, "tip")
        else
            a.line(2, 6, 1, 2, "vine", 2)
            a.line(5, 6, 6, 1, "vine", 2)
            a.set(0, 1, "tip")
            a.set(3, 3, "tip")
            a.set(7, 0, "tip")
            a.set(4, 4, "tip")
            a.set(7, 3, "tip")
        end
    end)
end

-- Decoration standing on the ground (bottom row touches the surface).
local function deco(name)
    local g = Grid.new(T, T)
    local function blade(x, h, c, tip)
        for y = T - h, T - 1 do
            Grid.set(g, x, y, c)
        end
        Grid.set(g, x, T - h - 1, tip)
    end
    if name == "tuft" then
        blade(2, 2, P.moss2, P.moss3)
        blade(3, 3, P.moss3, P.moss4)
        blade(5, 1, P.moss2, P.moss3)
    elseif name == "tuft2" then
        blade(1, 1, P.moss2, P.moss3)
        blade(4, 2, P.moss3, P.moss4)
        blade(5, 3, P.moss2, P.moss3)
        blade(6, 1, P.moss2, P.moss3)
    elseif name == "fern" then
        for i, c in ipairs({ P.moss2, P.moss3, P.moss3, P.moss2 }) do
            local x = i + 1
            local h = (i == 2 or i == 3) and 4 or 2
            for y = T - h, T - 1 do
                Grid.set(g, x, y, c)
            end
        end
        Grid.set(g, 1, T - 3, P.moss2)
        Grid.set(g, 6, T - 3, P.moss2)
        Grid.set(g, 2, T - 5, P.moss3)
        Grid.set(g, 5, T - 5, P.moss3)
    elseif name == "shroom" then
        Grid.set(g, 2, T - 1, P.soil4)
        Grid.set(g, 2, T - 2, P.soil4)
        Grid.set(g, 1, T - 3, P.accent2)
        Grid.set(g, 2, T - 3, P.accent3)
        Grid.set(g, 3, T - 3, P.accent2)
        Grid.set(g, 5, T - 1, P.soil4)
        Grid.set(g, 5, T - 2, P.accent3)
    elseif name == "pebble" then
        Grid.set(g, 3, T - 1, P.soil3)
        Grid.set(g, 4, T - 1, P.soil3)
        Grid.set(g, 3, T - 2, P.soil4)
        Grid.set(g, 4, T - 2, P.soil3)
    elseif name == "roots" or name == "roots2" then
        local xs = name == "roots" and { 1, 4, 6 } or { 2, 3, 6 }
        for i, x in ipairs(xs) do
            local len = 2 + (i * 3 + #name) % 4
            for y = 0, len - 1 do
                Grid.set(g, x + (y > 2 and 1 or 0), y, y < len - 1 and P.bark1 or P.bark2)
            end
        end
    end
    return g
end

-- Every tile as { name, grid }.
function tiles.entries()
    local list = {}
    local function add(name, grid)
        list[#list + 1] = { name = name, grid = grid }
    end
    for open = 0, 15 do
        local top = band(open, tiles.TOP) > 0
        for depth = top and 0 or 1, top and 0 or tiles.MAX_DEPTH do
            for v = 1, tiles.VARIANTS do
                add(tiles.groundName(open, depth, v), ground(open, depth, v))
                add(tiles.groundName(open, depth, v, true), ground(open, depth, v, true))
            end
        end
    end
    for _, sides in ipairs({ 0, tiles.LEFT, tiles.RIGHT, tiles.LEFT + tiles.RIGHT }) do
        for v = 1, tiles.BARK_VARIANTS do
            for depth = 1, 2 do
                for shade = 1, tiles.BARK_SHADES do
                    add(tiles.barkName(sides, v, depth, shade), bark(sides, v, depth, shade))
                    if sides == 0 then
                        local name = tiles.barkName(sides, v, depth, shade, true)
                        add(name, bark(sides, v, depth, shade, true))
                    end
                end
            end
        end
    end
    for _, kind in ipairs({ "l", "m", "r", "s" }) do
        add("branch_" .. kind, branch(kind))
        add("crumble_" .. kind, crumble(kind))
    end
    for v = 1, 2 do
        add("thorn_" .. v, thorn(v))
    end
    for _, name in ipairs(tiles.DECO) do
        add("deco_" .. name, deco(name))
    end
    for _, name in ipairs(tiles.HANGING) do
        add("deco_" .. name, deco(name))
    end
    return list
end

return tiles
