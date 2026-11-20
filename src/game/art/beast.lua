-- The shadow beast: a big round shadow that floats, violet flame tongues
-- rising from its head, magenta eyes with a white glint. The light it
-- stole sits inside as a gold core that shows through a crack only while
-- it is dazed: then it slumps onto the floor and its flames die to smoke.
-- Faces right; the view mirrors it. Drawn with the sprite kit (a shaded
-- sphere lit from the top left). Pure: colour grids out.
local P = require("src.game.palette")
local SpriteKit = require("src.core.sprite_kit")
local D = require("src.core.dither")

local floor, sin, sqrt, max = math.floor, math.sin, math.sqrt, math.max

local beast = {}

local W, H = 36, 40
local CX, BOTTOM, R = 17, 36, 11.5 -- body centre column, body bottom row, radius

local kit = {
    materials = {
        body = { P.shadow1, P.shadow2, P.shadow3, P.hazard2 },
        flame = { P.hazard2, P.hazard3, P.hazard4 },
        tip = P.eye,
        eye = P.eye,
        glint = P.text,
        lid = P.shadow1,
        mouth = P.shadow1,
        core = { P.light2, P.light3, P.light4 },
        crack = P.light4,
        smoke = P.hazard2,
    },
    outline = { body = P.hazard3, flame = P.hazard2, core = P.light1 },
    ink = P.ink,
}

-- The pixel on the hitbox's bottom centre.
beast.FEET = { x = CX, y = BOTTOM }

-- Flame tongues along the top of a body of radii rx, ry centred at
-- (CX, cy): heights scaled by `scale`, swaying with `phase`, leaning by
-- `lean` px per row (negative: trailing behind a charge).
local function flames(a, cy, rx, ry, scale, phase, lean)
    local offsets = { -8, -4, 0, 4, 8 }
    local heights = { 5, 9, 12, 9, 5 }
    for i, off in ipairs(offsets) do
        local edge = cy - ry * sqrt(max(0, 1 - (off / rx) ^ 2)) + 3
        local h = floor(heights[i] * scale + 0.5)
        -- A tongue of stacked discs, wide at the base, tapering and
        -- swaying towards a magenta tip; neighbours merge into a crown.
        for k = 0, h do
            local t = k / h
            local sway = sin((k + phase + i * 1.7) / 2.2) * (0.4 + t)
            local x = CX + off + sway + k * lean
            a.disc(x, edge - k, 2.8 * (1 - t) + 0.4, "flame")
        end
        a.set(CX + off + sin((h + phase + i * 1.7) / 2.2) * 1.4 + h * lean, edge - h - 1, "tip")
    end
end

-- Two eyes towards the facing side; `open` 0 closed (lids), 1 narrowed,
-- 2 open.
local function eyes(a, cy, open)
    for _, ex in ipairs({ CX + 2, CX + 7 }) do
        if open == 0 then
            a.rect(ex, cy - 1, 3, 1, "lid")
        else
            local h = open == 1 and 2 or 4
            a.rect(ex, cy - h + 1, 3, h, "eye")
            a.set(ex, cy - h + 1, "glint")
        end
    end
end

-- One pose: opts.rx, ry (body radii), lift (px above the floor), flame
-- (scale, 0 for smoke), phase, lean, eye (0, 1, 2), core (radius, 0
-- none), mouth, flash (the whole sprite white).
local function pose(o)
    local g = SpriteKit.render(W, H, kit, function(a)
        local rx, ry = o.rx or R, o.ry or R
        local cy = BOTTOM - ry - (o.lift or 0)
        a.ellipse(CX, cy, rx, ry, "body")
        if (o.flame or 0) > 0 then
            flames(a, cy, rx, ry, o.flame, o.phase or 0, o.lean or 0)
        else
            for i, dx in ipairs({ -5, 1, 6 }) do
                local y = cy - ry - 1 - ((o.phase or 0) + i) % 3
                a.set(CX + dx, y, "smoke")
                a.set(CX + dx + 1, y - 2, "smoke")
            end
        end
        eyes(a, cy - 1, o.eye or 2)
        if o.mouth then
            a.ellipse(CX + 4.5, cy + 6, 5, 3.5, "mouth")
            a.rect(CX + 2, cy + 7, 6, 2, "eye")
        end
        if (o.core or 0) > 0 then
            a.disc(CX - 1, cy + 3, o.core, "core")
            a.line(CX - 1, cy + 3 - o.core - 2, CX - 3, cy + 3, "crack")
            a.line(CX + 1, cy + 3, CX + 3, cy + 3 + o.core + 1, "crack")
        end
    end)
    if o.flash then
        for i = 1, g.w * g.h do
            if g[i] then
                g[i] = P.text
            end
        end
    end
    return g
end

-- Only the eyes, where a floating beast's eyes would be: in the dark they
-- glint before a lunge. `open` as in eyes().
local function eyesOnly(open)
    return SpriteKit.render(W, H, kit, function(a)
        eyes(a, BOTTOM - R - 2 - 1, open)
    end)
end

-- Dissolving after the last hit (k = 1..3): the core swells, light cracks
-- spread through the body and more of it crumbles away each frame.
local function dissolve(k)
    local g = pose({ rx = 12.5, ry = 11, flame = 0, phase = k, eye = 0, core = 3 + k })
    for y = 0, g.h - 1 do
        for x = 0, g.w - 1 do
            local i = y * g.w + x + 1
            if g[i] then
                local h = D.hash(x * 3 + 7, y * 5 + 11)
                if h < k * 0.25 then
                    g[i] = false
                elseif h < k * 0.25 + 0.12 * k then
                    g[i] = P.light4
                end
            end
        end
    end
    return g
end

-- Animation name -> list of pose options.
local FRAMES = {
    float = {
        { lift = 2, flame = 1, phase = 0 },
        { lift = 3, flame = 1, phase = 2 },
        { lift = 3, flame = 1.1, phase = 4 },
        { lift = 2, flame = 1, phase = 6 },
    },
    crouch = {
        { rx = 13, ry = 10, flame = 1.45, phase = 1, eye = 1 },
        { rx = 13, ry = 10, flame = 1.6, phase = 3, eye = 1 },
    },
    charge = {
        { rx = 13, ry = 10.5, lift = 1, flame = 1.1, phase = 0, lean = -0.9, eye = 1 },
        { rx = 13, ry = 10.5, lift = 1, flame = 1.1, phase = 3, lean = -1, eye = 1 },
    },
    daze = {
        { rx = 13.5, ry = 9, flame = 0, phase = 0, eye = 0, core = 3.5 },
        { rx = 13.5, ry = 9, flame = 0, phase = 1, eye = 0, core = 4.2 },
    },
    flinch = {
        { rx = 13.5, ry = 9.5, flame = 0, phase = 2, eye = 2, core = 3 },
    },
    roar = {
        { rx = 12.5, ry = 12.5, flame = 1.7, phase = 0, eye = 2, mouth = true },
        { rx = 12.5, ry = 12.5, flame = 1.9, phase = 3, eye = 2, mouth = true },
    },
    flash = {
        { rx = 13.5, ry = 9.5, flame = 0, eye = 2, flash = true },
    },
}

beast.ANIMS = { "float", "crouch", "charge", "daze", "flinch", "roar", "flash" }
beast.DISSOLVE = 3 -- frames of the dissolve

function beast.name(anim, frame)
    return ("beast_%s_%d"):format(anim, frame)
end

function beast.count(anim)
    if anim == "dissolve" then
        return beast.DISSOLVE
    elseif anim == "eyes" then
        return 2
    end
    return #FRAMES[anim]
end

function beast.entries()
    local list = {}
    for _, anim in ipairs(beast.ANIMS) do
        for i, o in ipairs(FRAMES[anim]) do
            list[#list + 1] = { name = beast.name(anim, i), grid = pose(o) }
        end
    end
    list[#list + 1] = { name = beast.name("eyes", 1), grid = eyesOnly(2) }
    list[#list + 1] = { name = beast.name("eyes", 2), grid = eyesOnly(1) }
    for k = 1, beast.DISSOLVE do
        list[#list + 1] = { name = beast.name("dissolve", k), grid = dissolve(k) }
    end
    return list
end

return beast
