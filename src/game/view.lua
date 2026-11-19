-- Draws the world from the one atlas built from src/game/art/. LÖVE-facing;
-- reads the world, never changes it. Everything comes from the same image
-- in alpha blend, so LÖVE's automatic batching merges the draws.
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
local Fx = require("src.game.fx")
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
    local p = world.player
    centred(lg, glow.name("cool", 1), floor(p.x) + p.w / 2, floor(p.y) + p.h / 2)
    lg.setColor(1, 1, 1)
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
    lg.draw(batch)
    drawGlows(lg, world)
    drawLanterns(lg, world)
    drawMotes(lg, world)
    drawEnemies(lg, world)
    drawPlayer(lg, world, anim)
    drawFx(lg, effects)
    lg.pop()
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
        if s.w < 64 and not name:match("^glow_") then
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
