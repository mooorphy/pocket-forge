-- Light motes, lanterns, the great lantern and HUD icons, drawn with the
-- sprite kit. Pure: colour grids out. Sizes leave a pixel for the outline.
local P = require("src.game.palette")
local SpriteKit = require("src.core.sprite_kit")
local Grid = require("src.game.art.grid")

local props = {}

local kit = {
    materials = {
        light = { P.light2, P.light3, P.light4 },
        core = P.light4,
        ember = { P.light2, P.light2, P.light3 },
        metal = { P.metal1, P.metal2, P.metal3 },
        glass = { P.metal1, P.metal1, P.metal2 },
        stone = { P.soil2, P.soil3, P.soil4 },
    },
    outline = { light = P.light1, core = P.light2, ember = P.light1, metal = P.metal1 },
    ink = P.ink,
}

-- Mote, 9x9 around a 5x5 core; frame 2 twinkles.
local function mote(frame)
    return SpriteKit.render(9, 9, kit, function(a)
        a.disc(4, 4, 2.3, "light")
        a.set(4, 4, "core")
        if frame == 2 then
            a.set(4, 1, "core")
            a.set(1, 4, "light")
            a.set(7, 4, "light")
        end
    end)
end

-- Lantern checkpoint, 10x18: a post with a caged lamp. lit: 0 off, 1 or 2
-- flame frames.
local function lantern(lit)
    return SpriteKit.render(10, 18, kit, function(a)
        a.rect(4, 8, 2, 8, "metal")
        a.rect(3, 15, 4, 2, "metal")
        a.rect(3, 1, 4, 1, "metal")
        a.rect(2, 2, 6, 6, "metal")
        a.rect(3, 3, 4, 4, lit > 0 and "light" or "glass")
        if lit > 0 then
            a.set(lit == 1 and 4 or 5, 4, "core")
            a.set(4, 5, "core")
        end
        a.set(4, 0, "metal")
    end)
end

-- Great lantern (level goal), 16x26: stone base, tall post, big lamp with
-- a pointed cap.
local function great(lit)
    return SpriteKit.render(16, 26, kit, function(a)
        a.rect(4, 22, 8, 3, "stone")
        a.rect(6, 12, 4, 10, "metal")
        a.rect(3, 4, 10, 9, "metal")
        a.rect(5, 2, 6, 2, "metal")
        a.rect(7, 1, 2, 1, "metal")
        a.rect(4, 5, 8, 7, lit > 0 and "light" or "glass")
        if lit > 0 then
            a.rect(lit == 1 and 6 or 7, 7, 3, 3, "core")
        end
        a.rect(7, 5, 2, 7, "metal")
        if lit == 0 then
            -- An ember waiting at the foot of the glass, over the bar.
            a.rect(6, 9, 4, 2, "ember")
        end
    end)
end

local function heart(full)
    return SpriteKit.render(9, 8, kit, function(a)
        local m = full and "light" or "glass"
        a.rect(2, 1, 2, 1, m)
        a.rect(5, 1, 2, 1, m)
        a.rect(1, 2, 7, 2, m)
        a.rect(2, 4, 5, 1, m)
        a.rect(3, 5, 3, 1, m)
        a.set(4, 6, m)
    end)
end

-- The arena door: a bramble wall 8 x 24 that grows up from the floor in
-- `step` thirds (1 to 3) when the fight starts: three twisting vines with
-- a lit left edge, cross strands, magenta-tipped thorns.
props.GATE_H = 24

local function gate(step)
    local H = props.GATE_H
    local g = Grid.new(8, H)
    for y = H - step * 8, H - 1 do
        for i, x0 in ipairs({ 1, 3.5, 6 }) do
            local x = math.floor(x0 + math.sin(y / 3 + i * 2) * 1.2 + 0.5)
            Grid.set(g, x, y, P.bark2)
            Grid.set(g, x - 1, y, P.bark3)
        end
        if y % 5 == 0 then
            for x = 0, 7 do
                Grid.set(g, x, y, P.bark1)
            end
        end
        if y % 4 == 1 then
            local side = (y % 8 == 1) and 0 or 7
            Grid.set(g, side, y, P.hazard3)
            Grid.set(g, side, y - 1, P.eye)
        end
    end
    return g
end

-- The fuse along a coming lunge's path: a dim dot not yet reached, a lit
-- dot, and the spark at the head.
local function fuse(kind)
    if kind == "dim" then
        local g = Grid.new(1, 1)
        Grid.set(g, 0, 0, P.hazard3)
        return g
    elseif kind == "lit" then
        local g = Grid.new(2, 2)
        for y = 0, 1 do
            for x = 0, 1 do
                Grid.set(g, x, y, P.eye)
            end
        end
        return g
    end
    local g = Grid.new(3, 3)
    Grid.set(g, 1, 0, P.eye)
    Grid.set(g, 0, 1, P.eye)
    Grid.set(g, 2, 1, P.eye)
    Grid.set(g, 1, 2, P.eye)
    Grid.set(g, 1, 1, P.text)
    return g
end

-- Particle sprites for src/game/fx.lua, two sizes per kind (big while
-- young, small when fading): spark (mote taken), puff (enemy defeated),
-- dust (landing). Plain pixels, no outline.
local function particle(kind, size)
    local tones = {
        spark = { P.light3, P.light4 },
        puff = { P.hazard2, P.hazard3 },
        dust = { P.soil3, P.soil4 },
        shock = { P.hazard3, P.hazard4 },
        wisp = { P.hazard3, P.eye },
    }
    local edge, core = tones[kind][1], tones[kind][2]
    local g = Grid.new(size, size)
    if size == 3 then
        Grid.set(g, 1, 0, edge)
        Grid.set(g, 0, 1, edge)
        Grid.set(g, 2, 1, edge)
        Grid.set(g, 1, 2, edge)
    end
    Grid.set(g, math.floor(size / 2), math.floor(size / 2), core)
    return g
end

function props.entries()
    return {
        { name = "spark_1", grid = particle("spark", 3) },
        { name = "spark_2", grid = particle("spark", 1) },
        { name = "puff_1", grid = particle("puff", 3) },
        { name = "puff_2", grid = particle("puff", 1) },
        { name = "dust_1", grid = particle("dust", 3) },
        { name = "dust_2", grid = particle("dust", 1) },
        { name = "mote_1", grid = mote(1) },
        { name = "mote_2", grid = mote(2) },
        { name = "lantern_off", grid = lantern(0) },
        { name = "lantern_on_1", grid = lantern(1) },
        { name = "lantern_on_2", grid = lantern(2) },
        { name = "great_off", grid = great(0) },
        { name = "great_on_1", grid = great(1) },
        { name = "great_on_2", grid = great(2) },
        { name = "heart_full", grid = heart(true) },
        { name = "heart_empty", grid = heart(false) },
        { name = "gate_1", grid = gate(1) },
        { name = "gate_2", grid = gate(2) },
        { name = "gate_3", grid = gate(3) },
        { name = "shock_1", grid = particle("shock", 3) },
        { name = "shock_2", grid = particle("shock", 1) },
        { name = "fuse_dim", grid = fuse("dim") },
        { name = "fuse_lit", grid = fuse("lit") },
        { name = "fuse_head", grid = fuse("head") },
        { name = "wisp_1", grid = particle("wisp", 3) },
        { name = "wisp_2", grid = particle("wisp", 1) },
    }
end

return props
