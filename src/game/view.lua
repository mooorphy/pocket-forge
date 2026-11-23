-- Draws the world from the one atlas built from src/game/art/. LÖVE-facing;
-- reads the world, never changes it. Everything comes from the same image
-- in alpha blend, so LÖVE's automatic batching merges the draws. On top
-- the light map: the night's darkness on a canvas at internal resolution
-- with light pools drawn in "lighten", multiplied over the scene (two more
-- draws); the HUD stays out of it.
local bit = require("bit")
local engineConfig = require("src.config")
local config = require("src.game.config")
local P = require("src.game.palette")
local strings = require("src.game.strings")
local D = require("src.core.dither")
local LB = require("src.game.platformer.level_builder")
local levels = require("src.game.levels")
local sheet = require("src.game.art.sheet")
local tiles = require("src.game.art.tiles")
local backdrop = require("src.game.art.backdrop")
local glow = require("src.game.art.glow")
local creatures = require("src.game.art.creatures")
local enemies = require("src.game.art.enemies")
local challenge = require("src.game.art.challenge")
local props = require("src.game.art.props")
local beastArt = require("src.game.art.beast")
local Boss = require("src.game.boss")
local light = require("src.game.art.light")
local Fx = require("src.game.fx")
local Ambient = require("src.game.ambient")
local atlas = require("src.engine.render.atlas")
local pixel = require("src.engine.render.pixel")
local font = require("src.engine.render.font")

local bor = bit.bor
local floor = math.floor
local VW, VH = engineConfig.VW, engineConfig.VH

local view = {}

local art -- { image, quads, sizes }
local names = {} -- atlas pieces in sheet order
local batches = {} -- level id -> its tile chunks { x0, x1, batch }
local lightCanvas
local ambient = Ambient.new()

function view.load()
    if art then
        return
    end
    local entries = {}
    for i, e in ipairs(sheet.entries()) do
        entries[i] = { name = e.name, data = pixel.fromGrid(e.grid) }
        names[i] = e.name
    end
    art = atlas.build(entries, sheet.ATLAS_W)
    lightCanvas = love.graphics.newCanvas(VW, VH)
end

-- A level's look (its `look` field over these defaults): the backdrop
-- theme, the light map's night colour, falling leaves or not, the lighter
-- earth tiles (caves).
local DEFAULT_LOOK = { backdrop = "forest", night = "night", leaves = true, lightEarth = false }
local looks = {}

local function lookOf(id)
    local look = looks[id]
    if not look then
        look = {}
        for k, v in pairs(DEFAULT_LOOK) do
            look[k] = v
        end
        for k, v in pairs(levels.byId[id].look or {}) do
            look[k] = v
        end
        looks[id] = look
    end
    return look
end

local function quad(lg, name, x, y, flip)
    local s = art.sizes[name]
    if flip then
        lg.draw(art.image, art.quads[name], x + s.w, y, 0, -1, 1)
    else
        lg.draw(art.image, art.quads[name], x, y)
    end
end

-- Draws a piece centred on (cx, cy).
local function centred(lg, name, cx, cy)
    local s = art.sizes[name]
    lg.draw(art.image, art.quads[name], floor(cx - s.w / 2), floor(cy - s.h / 2))
end

local function groundOpen(L, tx, ty)
    local function open(x, y)
        return not LB.isSolid(LB.tileAt(L, x, y))
    end
    local m = 0
    -- Above the level counts as solid here: ground reaching the top row
    -- (cave ceilings, walls) runs on out of sight, no grass on it.
    if ty > 0 and open(tx, ty - 1) then
        m = bor(m, tiles.TOP)
    end
    if open(tx - 1, ty) then
        m = bor(m, tiles.LEFT)
    end
    if open(tx + 1, ty) then
        m = bor(m, tiles.RIGHT)
    end
    -- Below the level counts as solid: the ground runs on out of sight.
    if ty + 1 < L.H and open(tx, ty + 1) then
        m = bor(m, tiles.BOTTOM)
    end
    return m
end

local function groundDepth(L, tx, ty)
    local d = 0
    while d < tiles.MAX_DEPTH and (ty - d - 1 < 0 or LB.isSolid(LB.tileAt(L, tx, ty - d - 1))) do
        d = d + 1
    end
    return d
end

local NO_TRUNKS = {}

local function pick(list, tx, ty, salt)
    return list[floor(D.hash(tx * 7 + salt, ty * 13) * #list) + 1]
end

-- All tiles of a level and their decoration in static batches, one per
-- CHUNK columns, so a frame draws only the one or two in view (cave levels
-- are mostly solid tiles).
local CHUNK = 64

-- The trunk (b.trunk) a tile lies in, or nil.
local function trunkAt(L, tx, ty)
    for _, t in ipairs(L.trunks or NO_TRUNKS) do
        if tx >= t.x0 and tx <= t.x1 and ty > t.top and ty <= t.bottom then
            return t
        end
    end
    return nil
end

-- A trunk's inside: bark, one grain variant per column, lit on its left
-- quarter and dark on its right third, a knot now and then away from its
-- sides.
local function barkTile(trunk, open, tx, ty, depth)
    local v = floor(D.hash(tx, 31) * tiles.BARK_VARIANTS) + 1
    local u = (tx - trunk.x0 + 0.5) / (trunk.x1 - trunk.x0 + 1)
    local shade = u < 0.25 and 3 or (u > 0.67 and 1 or 2)
    local knot = open == 0 and D.hash(tx, ty + 90) < 0.03
    return tiles.barkName(open, v, depth > 1 and 2 or 1, shade, knot)
end

local function buildChunk(L, look, cx0, cx1)
    local T = L.T
    local lg = love.graphics
    local batch = lg.newSpriteBatch(art.image, (cx1 - cx0 + 1) * L.H, "static")
    local function add(name, tx, ty)
        batch:add(art.quads[name], tx * T, ty * T)
    end
    for ty = 0, L.H - 1 do
        for tx = cx0, cx1 do
            local c = LB.tileAt(L, tx, ty)
            if c == LB.GROUND then
                local open = groundOpen(L, tx, ty)
                local top = bit.band(open, tiles.TOP) > 0
                local v = floor(D.hash(tx, ty) * tiles.VARIANTS) + 1
                local depth = top and 0 or groundDepth(L, tx, ty)
                local trunk = not top and trunkAt(L, tx, ty)
                if trunk then
                    add(barkTile(trunk, open, tx, ty, depth), tx, ty)
                else
                    add(tiles.groundName(open, depth, v, look.lightEarth), tx, ty)
                end
                local above = LB.tileAt(L, tx, ty - 1)
                if top and above == LB.AIR and ty > 0 and D.hash(tx, ty + 50) < 0.45 then
                    add("deco_" .. pick(tiles.DECO, tx, ty, 3), tx, ty - 1)
                end
                if bit.band(open, tiles.BOTTOM) > 0 and D.hash(tx, ty + 70) < 0.6 then
                    add("deco_" .. pick(tiles.HANGING, tx, ty, 5), tx, ty + 1)
                end
            elseif c == LB.PLATFORM then
                local l = LB.tileAt(L, tx - 1, ty) == LB.PLATFORM
                local r = LB.tileAt(L, tx + 1, ty) == LB.PLATFORM
                local kind = (l and r) and "m" or (l and "r" or (r and "l" or "s"))
                add("branch_" .. kind, tx, ty)
            elseif c == LB.HAZARD then
                add("thorn_" .. (floor(D.hash(tx, ty) * 2) + 1), tx, ty)
            end
        end
    end
    return { x0 = cx0 * T, x1 = (cx1 + 1) * T, batch = batch }
end

local function buildChunks(L, look)
    local list = {}
    for cx0 = 0, L.W - 1, CHUNK do
        list[#list + 1] = buildChunk(L, look, cx0, math.min(L.W - 1, cx0 + CHUNK - 1))
    end
    return list
end

-- A layer piece at screen row y, repeated across the screen from x off.
local function band(lg, name, off, y)
    quad(lg, name, off, y)
    if off + backdrop.LAYER_W < VW then
        quad(lg, name, off + backdrop.LAYER_W, y)
    end
end

-- camY runs from 0 (level top in view) to maxY (level bottom in view);
-- each layer scrolls its share of it. Pieces off the screen are skipped.
-- h: the target's height (default the screen's; the cover is taller).
local function drawBackdrop(lg, theme, camX, camY, maxY, h)
    h = h or VH
    local skyRange = backdrop.SKY_H - h
    local skyY = maxY > 0 and floor(skyRange * camY / maxY) or skyRange
    quad(lg, theme.sky, 0, -skyY)
    local W, up = backdrop.LAYER_W, maxY - camY
    local far = theme.far
    local farY = far.y + floor(up * far.parallax)
    if farY < h then
        band(lg, far.name, -(floor(camX * far.parallax) % W), farY)
    end
    for _, layer in ipairs(theme.layers) do
        local p = layer.parallax
        local off, scroll = -(floor(camX * p) % W), floor(camY * p)
        for y = -(scroll % backdrop.STRIP_H), h - 1, backdrop.STRIP_H do
            band(lg, layer.name .. "_strip", off, y)
        end
        if layer.topH > scroll then
            band(lg, layer.name .. "_top", off, -scroll)
        end
        local bottomY = h - layer.bottomH + floor(up * p)
        if bottomY < h then
            band(lg, layer.name .. "_bottom", off, bottomY)
        end
    end
end

local function flicker(world, salt)
    return floor((world.frame + salt * 7) / 9) % 2 + 1
end

local function drawGlows(lg, world, opts)
    local L = world.level
    lg.setColor(1, 1, 1, glow.ALPHA)
    for i, cp in ipairs(L.checkpoints) do
        if cp.active then
            centred(lg, glow.name("lantern", flicker(world, i)), cp.x + cp.w / 2, cp.y + 4)
        end
    end
    local g = L.goal
    if world.status == "won" then
        centred(lg, glow.name("great", flicker(world, 0)), g.x + g.w / 2, g.y + 8)
    else
        -- The unlit goal keeps an ember, so it reads from afar.
        centred(lg, glow.name("lantern", flicker(world, 0)), g.x + g.w / 2, g.y + 10)
    end
    for i, e in ipairs(L.entities) do
        if e.kind == "mote" and not e.taken then
            local bob = floor(math.sin((world.frame + i * 13) / 12) + 0.5)
            centred(lg, glow.name("small", flicker(world, i)), e.x + e.w / 2, e.y + e.h / 2 + bob)
        end
    end
    for i, e in ipairs(L.plats) do
        if e.platform == "mover" then
            centred(lg, glow.name("leaf", flicker(world, i)), e.x + e.w / 2, e.y + 2)
        end
    end
    if opts.player ~= false then
        local p = world.player
        centred(lg, glow.name("cool", 1), floor(p.x) + p.w / 2, floor(p.y) + p.h / 2)
    end
    lg.setColor(1, 1, 1)
end

-- A row of pieces (prefix .. "_l" / "_m" / "_r") w px wide from (x, y).
local function pieces(lg, prefix, x, y, w)
    local n = floor(w / config.T)
    for i = 0, n - 1 do
        local kind = (i == 0 and n > 1) and "l" or ((i == n - 1 and n > 1) and "r" or "m")
        quad(lg, prefix .. "_" .. kind, x + i * config.T, y)
    end
end

local function drawPlatforms(lg, world)
    local c = config.crumble
    for _, e in ipairs(world.level.plats) do
        if e.platform == "mover" then
            pieces(lg, "leaf", e.x, e.y, e.w)
        elseif e.state ~= "fall" or e.drop < 3 * config.T then
            local dx = 0
            if e.state == "shake" then
                dx = floor(world.frame / c.shakeEvery) % 2 == 0 and -1 or 1
            end
            pieces(lg, "crumble", e.x + dx, e.y + floor(e.drop), e.w)
        end
    end
end

-- The shadow a pod casts on the floor: from wobbling until it lands it
-- grows as the pod comes down.
local function drawPodShadows(lg, world)
    local c = config.pod
    lg.setColor(1, 1, 1, 0.85)
    for _, e in ipairs(world.level.entities) do
        if e.pod and e.floorY and (e.state == "wobble" or e.state == "drop") then
            local size
            if e.state == "wobble" then
                size = e.t > c.wobble / 2 and 2 or 1
            else
                size = (e.y - e.homeY) > (e.floorY - e.homeY) / 2 and 3 or 2
            end
            -- On the floor's top edge (the grass), where it reads best.
            centred(lg, "shadow_" .. size, e.x + e.w / 2, e.floorY + 1)
        end
    end
    lg.setColor(1, 1, 1)
end

local function drawPods(lg, world)
    for _, e in ipairs(world.level.entities) do
        if e.pod and e.state ~= "gone" then
            local name = "pod_hang"
            local dx = 0
            if e.state == "drop" then
                name = "pod_drop"
            elseif e.state == "grow" then
                name = "pod_bud"
            elseif e.state == "wobble" then
                dx = floor(world.frame / 3) % 2 == 0 and -1 or 1
            end
            quad(
                lg,
                name,
                floor(e.x + e.w / 2 - challenge.POD_W / 2) + dx,
                floor(e.y) - challenge.POD_TOP
            )
        end
    end
end

local function drawLanterns(lg, world)
    local L = world.level
    for i, cp in ipairs(L.checkpoints) do
        local name = cp.active and ("lantern_on_" .. flicker(world, i)) or "lantern_off"
        local s = art.sizes[name]
        quad(lg, name, cp.x + floor((cp.w - s.w) / 2), cp.y + cp.h - s.h + 1)
    end
    local g = L.goal
    local name = world.status == "won" and ("great_on_" .. flicker(world, 0)) or "great_off"
    local s = art.sizes[name]
    quad(lg, name, g.x + floor((g.w - s.w) / 2), g.y + g.h - s.h + 1)
end

local function drawMotes(lg, world)
    for i, e in ipairs(world.level.entities) do
        if e.kind == "mote" and not e.taken then
            local bob = floor(math.sin((world.frame + i * 13) / 12) + 0.5)
            local twinkle = floor((world.frame + i * 17) / 20) % 4 == 0 and 2 or 1
            centred(lg, "mote_" .. twinkle, e.x + e.w / 2, e.y + e.h / 2 + bob)
        end
    end
end

-- Placeholder shapes until the enemy sprites arrive.
-- A sprite with its feet pixel on the bottom centre of a w x h box at
-- (x, y); sprites face right and are mirrored for facing < 0.
local function anchored(lg, name, feet, x, y, w, h, facing)
    local s = art.sizes[name]
    local cx, fy = floor(x) + floor(w / 2), floor(y) + h - 1
    if facing > 0 then
        quad(lg, name, cx - feet.x, fy - feet.y)
    else
        quad(lg, name, cx - s.w + 1 + feet.x, fy - feet.y, true)
    end
end

local function drawEnemies(lg, world)
    lg.setColor(1, 1, 1)
    for i, e in ipairs(world.level.entities) do
        if e.enemy and e.alive then
            local speed = e.kind == "shade" and config.anim.shadeFlap or config.anim.crawlerStep
            local frame = floor((world.frame + i * 5) / speed) % enemies.count(e.kind) + 1
            anchored(
                lg,
                enemies.name(e.kind, frame),
                enemies.feet(e.kind),
                e.x,
                e.y,
                e.w,
                e.h,
                e.vx
            )
        end
    end
end

-- The beast's animation per state: { anim, frames per pose (0 holds the
-- first pose), shake (px of a tremble) }.
local BEAST_ANIM = {
    wake = { "float", 12, 0 },
    prowl = { "float", 8, 0 },
    retreat = { "float", 8, 0 },
    crouch = { "crouch", 4, 1 },
    charge = { "charge", 4, 0 },
    daze = { "daze", 10, 0 },
    flinch = { "flinch", 0, 1 },
    roar = { "roar", 5, 1 },
    open = { "daze", 10, 0 },
}
local SITTING = { daze = true, flinch = true, open = true }
-- Drawn over the darkness in phase 2 (drawBeastOver), not lit by it.
local OVER = { glint = true, lunge = true, down = true }
local FLASH = 8 -- frames the beast flashes white after a hit
local DARK_STEP = 15 -- frames per step of the night swallowed or returning

-- The arena door once shut (growing up in three steps) and the beast: a
-- shadow on the floor under it while it floats, white flashes after a hit.
local function drawArena(lg, world)
    local a, T = world.level.arena, world.level.T
    if world.doorFrame then
        local step = math.min(3, 1 + floor((world.frame - world.doorFrame) / 6))
        quad(lg, "gate_" .. step, a.door * T, a.top * T - props.GATE_H)
    end
    local b = world.beast
    if b and b.safe then
        -- Motes mark the spots the coming lunge misses.
        for i, s in ipairs(b.safe) do
            local bob = floor(math.sin((world.frame + i * 13) / 12) + 0.5)
            local twinkle = floor((world.frame + i * 17) / 20) % 4 == 0 and 2 or 1
            centred(lg, "mote_" .. twinkle, s.x, s.y - 6 + bob)
        end
    end
    local anim = b and BEAST_ANIM[b.state]
    if not anim or OVER[b.state] then
        return
    end
    if not SITTING[b.state] then
        lg.setColor(1, 1, 1, 0.85)
        centred(lg, "shadow_3", b.x + b.w / 2, a.top * T + 1)
        lg.setColor(1, 1, 1)
    end
    local name
    local since = world.hitFrame and world.frame - world.hitFrame
    if since and since < FLASH and since % 4 < 2 then
        name = beastArt.name("flash", 1)
    else
        local frame = anim[2] > 0 and floor(world.frame / anim[2]) % beastArt.count(anim[1]) + 1
            or 1
        name = beastArt.name(anim[1], frame)
    end
    local dx = anim[3] > 0 and (floor(world.frame / 3) % 2 == 0 and -anim[3] or anim[3]) or 0
    anchored(lg, name, beastArt.FEET, b.x + dx, b.y, b.w, b.h, b.dir)
end

-- The fuse while the eyes glint: dots every FUSE_STEP px along the middle
-- of the coming lunge's path (a sweep from its wall to the far one, a dive
-- down to the floor), lighting up one after another from the beast's side
-- with a spark at the head; it reaches the end as the lunge starts.
local FUSE_STEP = 6

local function drawFuse(lg, world)
    local b = world.beast
    local a = b.arena
    local x, y, dx, dy, n
    if b.vy > 0 then
        x, y, dx, dy = b.x + b.w / 2, b.y + b.h / 2, 0, FUSE_STEP
        n = floor((a.floorY - y) / FUSE_STEP)
    else
        x, y, dx, dy = b.x + b.w / 2, b.y + b.h / 2, b.dir * FUSE_STEP, 0
        n = floor((a.x1 - a.x0 - b.w) / FUSE_STEP)
    end
    local lit = floor(n * math.min(1, b.t / config.boss.glint))
    for i = 0, n do
        local name = i < lit and "fuse_lit" or (i == lit and "fuse_head" or "fuse_dim")
        centred(lg, name, x + i * dx, y + i * dy)
    end
end

-- Phase 2 over the darkness: the fuse and the eyes glinting where it will
-- come from, the lunge, the dissolve after the last hit.
local function drawBeastOver(lg, world)
    local b = world.beast
    if not (b and OVER[b.state]) then
        return
    end
    if b.state == "glint" then
        drawFuse(lg, world)
    end
    local name
    if b.state == "glint" then
        name = beastArt.name("eyes", floor(world.frame / 6) % 2 + 1)
    elseif b.state == "lunge" then
        name = beastArt.name("charge", floor(world.frame / 4) % 2 + 1)
    else
        local per = config.boss.down * engineConfig.FPS / beastArt.DISSOLVE
        local k = math.min(beastArt.DISSOLVE, 1 + floor((world.frame - world.downFrame) / per))
        name = beastArt.name("dissolve", k)
    end
    anchored(lg, name, beastArt.FEET, b.x, b.y, b.w, b.h, b.dir)
end

-- The light map's night: the level's, swallowed step by step into the
-- abyss when phase 2 starts, and back once the beast goes down.
local function nightOf(world, look)
    local dark = P.DARK
    if world.downFrame then
        local k = #dark - floor((world.frame - world.downFrame) / DARK_STEP)
        if k >= 1 then
            return dark[k]
        end
    elseif world.phaseFrame then
        return dark[math.min(#dark, 1 + floor((world.frame - world.phaseFrame) / DARK_STEP))]
    end
    return P[look.night]
end

-- Camera shake (whole px, from the frame counter): hardest when the beast
-- goes down, hard after a hit, light when it hits a wall and while it
-- roars.
local function shake(world)
    local amp = 0
    local hit = world.hitFrame and world.frame - world.hitFrame
    local wall = world.wallFrame and world.frame - world.wallFrame
    local down = world.downFrame and world.frame - world.downFrame
    if down and down < 90 then
        amp = down < 24 and 4 or (down < 60 and 2 or 1)
    elseif hit and hit < 14 then
        amp = hit < 7 and 3 or 1
    elseif wall and wall < 8 then
        amp = 1
    elseif world.beast and world.beast.state == "roar" then
        amp = 1
    end
    if amp == 0 then
        return 0, 0
    end
    local f = world.frame
    return (f % 2 == 0 and amp or -amp), (floor(f / 2) % 2 == 0 and amp or -amp)
end

-- Particle callbacks: module-level so drawing allocates nothing.
local cur = { lg = nil, L = nil }
local FIREFLY = { "firefly_1", "firefly_2" }
local LEAFBIT = { "leafbit_1", "leafbit_2" }

local function inAir(x, y)
    local L = cur.L
    return not LB.isSolid(LB.tileAt(L, floor(x / L.T), floor(y / L.T)))
end
local function drawFirefly(x, y, sprite)
    if inAir(x, y) then
        centred(cur.lg, FIREFLY[sprite], x, y)
    end
end
local function drawSpore(x, y)
    if inAir(x, y) then
        quad(cur.lg, "spore", floor(x), floor(y))
    end
end
local function drawLeafBit(x, y, sprite)
    if inAir(x, y) then
        centred(cur.lg, LEAFBIT[sprite], x, y)
    end
end
local function fireflyLight(x, y, sprite)
    if sprite == 2 and inAir(x, y) then
        centred(cur.lg, "light_firefly", x, y)
    end
end

local function drawAmbient(world, look, camX, camY)
    ambient:each("spores", world.frame, camX, camY, drawSpore)
    if look.leaves then
        ambient:each("leaves", world.frame, camX, camY, drawLeafBit)
    end
    ambient:each("fireflies", world.frame, camX, camY, drawFirefly)
end

local NO_SPOTS = {}

-- The light map: night everywhere, pools of light lifting it, multiplied
-- over everything drawn so far.
local function drawLightMap(lg, world, look, camX, camY, opts)
    local L, pools = world.level, light
    local screen = lg.getCanvas()
    lg.setCanvas(lightCanvas)
    local night = opts.night or nightOf(world, look)
    lg.clear(night[1], night[2], night[3], 1)
    lg.setBlendMode("lighten", "premultiplied")
    lg.push()
    lg.translate(-camX, -camY)
    for _, cp in ipairs(L.checkpoints) do
        if cp.active then
            centred(lg, pools.name("lantern"), cp.x + cp.w / 2, cp.y + 4)
        end
    end
    local g = L.goal
    if world.status == "won" then
        centred(lg, pools.name("great"), g.x + g.w / 2, g.y + 8)
    else
        centred(lg, pools.name("ember"), g.x + g.w / 2, g.y + 10)
    end
    for i, e in ipairs(L.entities) do
        if e.kind == "mote" and not e.taken then
            local bob = floor(math.sin((world.frame + i * 13) / 12) + 0.5)
            centred(lg, pools.name("mote"), e.x + e.w / 2, e.y + e.h / 2 + bob)
        end
    end
    for _, e in ipairs(L.plats) do
        if e.platform == "mover" then
            centred(lg, pools.name("leaf"), e.x + e.w / 2, e.y + 2)
        end
    end
    ambient:each("fireflies", world.frame, camX, camY, fireflyLight)
    local b = world.beast
    if b and Boss.open(b) then
        centred(lg, pools.name("core"), b.x + b.w / 2, b.y + b.h / 2)
    end
    -- A hit flares the leaking light around the beast; going down, it
    -- burns until it is gone.
    local flare = world.hitFrame and world.frame - world.hitFrame < 12
    if b and (flare or b.state == "down") then
        centred(lg, pools.name("great"), b.x + b.w / 2, b.y + b.h / 2)
    end
    for _, s in ipairs(b and b.safe or NO_SPOTS) do
        centred(lg, pools.name("safe"), s.x, s.y - 6)
    end
    if opts.player ~= false then
        local p = world.player
        local dark = b and b.phase == 2 and b.state ~= "down" and b.state ~= "gone"
        local own = opts.creaturePool or (dark and "creatureDark" or "creature")
        centred(lg, pools.name(own), floor(p.x) + p.w / 2, floor(p.y) + p.h / 2)
    end
    lg.pop()
    for _, extra in ipairs(opts.pools or NO_SPOTS) do
        centred(lg, pools.name(extra[1]), extra[2], extra[3])
    end
    lg.setCanvas(screen)
    lg.setBlendMode("multiply", "premultiplied")
    lg.draw(lightCanvas, 0, 0)
    lg.setBlendMode("alpha")
end

local function drawFx(lg, effects)
    lg.setColor(1, 1, 1)
    for _, p in ipairs(effects.pool) do
        if p.on then
            centred(lg, p.kind .. "_" .. Fx.frame(p), p.x, p.y)
        end
    end
end

local function drawCreature(lg, name, id, p, x, y)
    anchored(lg, name, creatures.feet(id), x, y, p.w, p.h, p.facing)
end

local function drawPlayer(lg, world, anim)
    local p, c = world.player, config.anim
    if world.invuln > 0 and anim.anim ~= "hurt" and floor(world.frame / 4) % 2 == 0 then
        return
    end
    local id = world.creatureId
    local name = creatures.name(id, anim.anim, anim.frame)
    for i = #c.ghosts, 1, -1 do
        local gx, gy = anim:ghost(c.ghosts[i])
        if gx then
            lg.setColor(1, 1, 1, c.ghostAlpha[i])
            drawCreature(lg, name, id, p, gx, gy)
        end
    end
    lg.setColor(1, 1, 1)
    drawCreature(lg, name, id, p, p.x, p.y)
end

local function drawHud(lg, world)
    lg.setColor(1, 1, 1)
    for i = 1, config.hearts do
        quad(lg, i <= world.hearts and "heart_full" or "heart_empty", 2 + (i - 1) * 8, 1)
    end
    quad(lg, "mote_1", 28, 0)
    local f = font.get("regular")
    lg.setFont(f)
    lg.setColor(P.light3)
    lg.print(strings.motes:format(world.motes, world.moteTotal), 38, 0)
    local t = floor(world.time)
    local s = strings.time:format(floor(t / 60), t % 60)
    lg.setColor(P.text)
    lg.print(s, VW - 4 - f:getWidth(s), 0)
end

-- An atlas piece at x, y (top left) or centred on cx, cy, for the screens.
-- A backdrop theme (art/backdrop.lua) at its resting position, filling a
-- target h px high (the catalogue cover).
function view.backdrop(themeName, h)
    drawBackdrop(love.graphics, backdrop.THEMES[themeName], 0, 0, 0, h)
end

function view.sprite(name, x, y, flip)
    quad(love.graphics, name, x, y, flip)
end

-- A sprite anchored by its feet pixel on a w x h box at x, y, facing
-- right (1) or left (-1), as the world's creatures are drawn.
function view.anchored(name, feet, x, y, w, h, facing)
    anchored(love.graphics, name, feet, x, y, w, h, facing)
end

function view.centred(name, cx, cy)
    centred(love.graphics, name, cx, cy)
end

local DRAW_ALL = {}

-- opts (optional): hud = false leaves the HUD out, player = false the
-- creature and its light (the title), pools = { { kind, x, y } } adds
-- light pools at screen positions, night (rgb) replaces the light map's
-- night, creaturePool names the creature's light pool (the prologue).
function view.draw(world, anim, effects, opts)
    opts = opts or DRAW_ALL
    local lg = love.graphics
    local L = world.level
    local look = lookOf(world.levelId)
    local chunks = batches[world.levelId]
    if not chunks then
        chunks = buildChunks(L, look)
        batches[world.levelId] = chunks
    end
    local sx, sy = shake(world)
    local camX, camY = floor(world.camera.x) + sx, floor(world.camera.y) + sy
    lg.clear(P.ink)
    lg.setColor(1, 1, 1)
    drawBackdrop(lg, backdrop.THEMES[look.backdrop], camX, camY, math.max(0, world.levelH - VH))
    lg.push()
    lg.translate(-camX, -camY)
    cur.lg, cur.L = lg, L
    for _, c in ipairs(chunks) do
        if c.x1 > camX and c.x0 < camX + VW then
            lg.draw(c.batch)
        end
    end
    drawPodShadows(lg, world)
    drawGlows(lg, world, opts)
    drawPlatforms(lg, world)
    drawLanterns(lg, world)
    drawMotes(lg, world)
    drawPods(lg, world)
    drawEnemies(lg, world)
    if L.arena then
        drawArena(lg, world)
    end
    drawAmbient(world, look, camX, camY)
    if opts.player ~= false then
        drawPlayer(lg, world, anim)
    end
    if effects then
        drawFx(lg, effects)
    end
    lg.pop()
    drawLightMap(lg, world, look, camX, camY, opts)
    if L.arena then
        lg.push()
        lg.translate(-camX, -camY)
        drawBeastOver(lg, world)
        lg.pop()
        -- The last hit: the screen flashes white.
        local down = world.downFrame and world.frame - world.downFrame
        if down and down < 8 then
            lg.setColor(1, 1, 1, 0.7 * (1 - down / 8))
            lg.rectangle("fill", 0, 0, VW, VH)
            lg.setColor(1, 1, 1)
        end
    end
    if opts.hud ~= false then
        drawHud(lg, world)
    end
    lg.setColor(1, 1, 1)
end

-- Atlas pieces side by side on the screen (the sprite sheet scenes): with
-- `prefix` only the pieces whose names start with it. The backdrop and the
-- glows are left out (the level scenes show them).
function view.drawSheet(prefix)
    local lg = love.graphics
    lg.clear(P.sky2)
    lg.setColor(1, 1, 1)
    local x, y, rowH = 2, 2, 0
    for _, name in ipairs(names) do
        local s = art.sizes[name]
        local wanted = not prefix or name:sub(1, #prefix) == prefix
        if wanted and s.w < 64 and not name:match("^glow_") and not name:match("^light_") then
            if x + s.w > VW - 2 then
                x, y, rowH = 2, y + rowH + 2, 0
            end
            quad(lg, name, x, y)
            x = x + s.w + 1
            rowH = math.max(rowH, s.h)
        end
    end
end

return view
