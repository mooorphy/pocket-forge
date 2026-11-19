-- Challenge entities: glowing leaves (moving platforms, built from end and
-- middle pieces like the branches), thorn pods and the shadow a pod casts
-- on the floor before it drops. Pure: colour grids out.
local config = require("src.game.config")
local P = require("src.game.palette")
local D = require("src.core.dither")
local SpriteKit = require("src.core.sprite_kit")
local Grid = require("src.game.art.grid")

local T = config.T

local challenge = {}

challenge.LEAF_KINDS = { "l", "m", "r" }

-- Leaf piece "l" (pointed tip), "m" or "r" (stem end), T wide: lit top
-- edge, a glowing vein along the middle, a darker underside.
local function leaf(kind)
    local g = Grid.new(T, 6)
    for x = 0, T - 1 do
        local y0, y1 = 0, 4
        if kind == "l" and x == 0 then
            y0, y1 = 1, 2
        elseif kind == "l" and x == 1 or kind == "r" and x == T - 2 then
            y1 = 3
        end
        if not (kind == "r" and x == T - 1) then
            for y = y0, y1 do
                local col = P.moss3
                if y == y0 then
                    col = P.moss4
                elseif y == y1 then
                    col = P.moss2
                elseif y == 2 then
                    col = P.accent3
                end
                Grid.set(g, x, y, col)
            end
        end
    end
    if kind == "r" then
        Grid.set(g, T - 1, 2, P.bark3)
        Grid.set(g, T - 1, 3, P.bark2)
    end
    -- Side veins branching off the middle one.
    if kind == "m" then
        Grid.set(g, 2, 1, P.accent2)
        Grid.set(g, 6, 3, P.accent2)
    else
        Grid.set(g, kind == "l" and 4 or 3, 1, P.accent2)
    end
    -- A drip of light under the middle.
    if kind == "m" then
        Grid.set(g, 4, 5, P.moss3)
    end
    return g
end

-- Pods are hazards: violet like the thorns, with the shadow creatures'
-- magenta on the spikes so they read as dangerous against the night.
local podKit = {
    materials = {
        vine = { P.hazard2, P.hazard3, P.hazard4 },
        tip = P.eye,
        stem = { P.bark1, P.bark2, P.bark3 },
    },
    outline = { vine = P.hazard1, tip = P.hazard1, stem = P.bark1 },
    ink = P.ink,
}

challenge.POD_W, challenge.POD_H = 11, 13
-- Sprite row where the pod's body (its hit box) starts; the stem above it
-- reaches into the ceiling.
challenge.POD_TOP = 4

-- Thorn pod: "hang" on its stem, "drop" without it, "bud" growing back.
local function pod(frame)
    return SpriteKit.render(challenge.POD_W, challenge.POD_H, podKit, function(a)
        if frame ~= "drop" then
            a.rect(5, 0, 1, frame == "bud" and 5 or 4, "stem")
        end
        if frame == "bud" then
            a.ellipse(5, 6.5, 1.5, 1.7, "vine")
            return
        end
        a.ellipse(5, 7.5, 3, 3.4, "vine")
        a.set(1, 6, "tip")
        a.set(9, 6, "tip")
        a.set(2, 10, "tip")
        a.set(8, 10, "tip")
        a.set(5, 12, "tip")
        a.set(5, 4, frame == "drop" and "tip" or "vine")
    end)
end

challenge.SHADOW_SIZES = { 7, 11, 15 }

-- Shadow on the floor's top edge, a flat ellipse with a dithered rim; size
-- 1 to 3.
local function shadow(size)
    local w = challenge.SHADOW_SIZES[size]
    local h = 3
    local g = Grid.new(w, h)
    local cx, cy = (w - 1) / 2, (h - 1) / 2
    for y = 0, h - 1 do
        for x = 0, w - 1 do
            local d = ((x - cx) / (w / 2)) ^ 2 + ((y - cy) / (h / 2)) ^ 2
            if d < 0.5 or (d < 1 and D.on(x, y, 0.5)) then
                Grid.set(g, x, y, P.shadow1)
            end
        end
    end
    return g
end

function challenge.entries()
    local list = {}
    for _, kind in ipairs(challenge.LEAF_KINDS) do
        list[#list + 1] = { name = "leaf_" .. kind, grid = leaf(kind) }
    end
    for _, frame in ipairs({ "hang", "drop", "bud" }) do
        list[#list + 1] = { name = "pod_" .. frame, grid = pod(frame) }
    end
    for size = 1, #challenge.SHADOW_SIZES do
        list[#list + 1] = { name = "shadow_" .. size, grid = shadow(size) }
    end
    return list
end

return challenge
