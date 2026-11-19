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
local sheet = require("src.game.art.sheet")
local tiles = require("src.game.art.tiles")
local backdrop = require("src.game.art.backdrop")
local glow = require("src.game.art.glow")
local creatures = require("src.game.art.creatures")
local enemies = require("src.game.art.enemies")
local challenge = require("src.game.art.challenge")
local light = require("src.game.art.light")
local Fx = require("src.game.fx")
local Ambient = require("src.game.ambient")
local atlas = require("src.engine.render.atlas")
local pixel = require("src.engine.render.pixel")
local font = require("src.engine.render.font")
local ui = require("src.engine.ui.widgets")

local bor = bit.bor
local floor = math.floor
local VW, VH = engineConfig.VW, engineConfig.VH

local view = {}

local art -- { image, quads, sizes }
local names = {} -- atlas pieces in sheet order
local batches = {} -- level id -> SpriteBatch of its tiles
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
    if open(tx, ty - 1) then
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
    while d < tiles.MAX_DEPTH and LB.isSolid(LB.tileAt(L, tx, ty - d - 1)) do
        d = d + 1
    end
    return d
end

local function pick(list, tx, ty, salt)
    return list[floor(D.hash(tx * 7 + salt, ty * 13) * #list) + 1]
end

-- All tiles of a level and their decoration in one static batch.
local function buildBatch(L)
    local T = L.T
    local lg = love.graphics
    local batch = lg.newSpriteBatch(art.image, L.W * L.H, "static")
    local function add(name, tx, ty)
        batch:add(art.quads[name], tx * T, ty * T)
    end
    for ty = 0, L.H - 1 do
        for tx = 0, L.W - 1 do
            local c = LB.tileAt(L, tx, ty)
            if c == LB.GROUND then
                local open = groundOpen(L, tx, ty)
                local top = bit.band(open, tiles.TOP) > 0
                local v = floor(D.hash(tx, ty) * tiles.VARIANTS) + 1
                add(tiles.groundName(open, top and 0 or groundDepth(L, tx, ty), v), tx, ty)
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
    return batch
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
local function drawBackdrop(lg, camX, camY, maxY)
    local skyRange = backdrop.SKY_H - VH
    local skyY = maxY > 0 and floor(skyRange * camY / maxY) or skyRange
    quad(lg, "sky", 0, -skyY)
    local W, up = backdrop.LAYER_W, maxY - camY
    local far = backdrop.FAR
    local farY = far.y + floor(up * far.parallax)
    if farY < VH then
        band(lg, far.name, -(floor(camX * far.parallax) % W), farY)
    end
    for _, layer in ipairs(backdrop.LAYERS) do
        local p = layer.parallax
        local off, scroll = -(floor(camX * p) % W), floor(camY * p)
        for y = -(scroll % backdrop.STRIP_H), VH - 1, backdrop.STRIP_H do
            band(lg, layer.name .. "_strip", off, y)
        end
        if layer.topH > scroll then
            band(lg, layer.name .. "_top", off, -scroll)
        end
        local bottomY = VH - layer.bottomH + floor(up * p)
        if bottomY < VH then
            band(lg, layer.name .. "_bottom", off, bottomY)
        end
    end
end

local function flicker(world, salt)
    return floor((world.frame + salt * 7) / 9) % 2 + 1
end

local function drawGlows(lg, world)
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
    local p = world.player
    centred(lg, glow.name("cool", 1), floor(p.x) + p.w / 2, floor(p.y) + p.h / 2)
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

local function drawAmbient(world, camX, camY)
    ambient:each("spores", world.frame, camX, camY, drawSpore)
    ambient:each("leaves", world.frame, camX, camY, drawLeafBit)
    ambient:each("fireflies", world.frame, camX, camY, drawFirefly)
end

-- The light map: night everywhere, pools of light lifting it, multiplied
-- over everything drawn so far.
local function drawLightMap(lg, world, camX, camY)
    local L, pools = world.level, light
    local screen = lg.getCanvas()
    lg.setCanvas(lightCanvas)
    lg.clear(P.night[1], P.night[2], P.night[3], 1)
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
    local p = world.player
    centred(lg, pools.name("creature"), floor(p.x) + p.w / 2, floor(p.y) + p.h / 2)
    lg.pop()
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

local function drawEnd(world)
    local w, h = 150, 38
    local x, y = floor((VW - w) / 2), floor((VH - h) / 2)
    ui.window(x, y, w, h)
    local won = world.status == "won"
    ui.centered(
        won and strings.won or strings.lost,
        y + 7,
        won and P.ui.accent or P.ui.text,
        "bold"
    )
    ui.centered(strings.again, y + 21, P.ui.dim)
end

function view.draw(world, anim, effects)
    local lg = love.graphics
    local L = world.level
    local batch = batches[world.levelId]
    if not batch then
        batch = buildBatch(L)
        batches[world.levelId] = batch
    end
    local camX, camY = floor(world.camera.x), floor(world.camera.y)
    lg.clear(P.ink)
    lg.setColor(1, 1, 1)
    drawBackdrop(lg, camX, camY, math.max(0, world.levelH - VH))
    lg.push()
    lg.translate(-camX, -camY)
    cur.lg, cur.L = lg, L
    lg.draw(batch)
    drawPodShadows(lg, world)
    drawGlows(lg, world)
    drawPlatforms(lg, world)
    drawLanterns(lg, world)
    drawMotes(lg, world)
    drawPods(lg, world)
    drawEnemies(lg, world)
    drawAmbient(world, camX, camY)
    drawPlayer(lg, world, anim)
    drawFx(lg, effects)
    lg.pop()
    drawLightMap(lg, world, camX, camY)
    drawHud(lg, world)
    if world.status ~= "running" then
        drawEnd(world)
    end
    lg.setColor(1, 1, 1)
end

-- Every atlas piece side by side on the screen (the sprite sheet scene);
-- the backdrop and the glows are left out (the level scenes show them).
function view.drawSheet()
    local lg = love.graphics
    lg.clear(P.sky2)
    lg.setColor(1, 1, 1)
    local x, y, rowH = 2, 2, 0
    for _, name in ipairs(names) do
        local s = art.sizes[name]
        if s.w < 64 and not name:match("^glow_") and not name:match("^light_") then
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
