-- Draws the world with plain rectangles (phase B, before the art pass).
-- LÖVE-facing; reads the world, never changes it.
local engineConfig = require("src.config")
local config = require("src.game.config")
local P = require("src.game.palette")
local strings = require("src.game.strings")
local LB = require("src.game.platformer.level_builder")
local font = require("src.engine.render.font")
local ui = require("src.engine.ui.widgets")

local floor = math.floor
local VW, VH = engineConfig.VW, engineConfig.VH

local view = {}

local RAMP = { fox = P.FOX, wyrm = P.WYRM }

-- Per level: rows of { x0, x1, tile } runs and the ground's top edges,
-- built once so a frame draws a few dozen rectangles instead of a tile
-- each.
local layouts = setmetatable({}, { __mode = "k" })

local function layout(L)
    local lay = layouts[L]
    if lay then
        return lay
    end
    lay = { runs = {}, edges = {} }
    for ty = 0, L.H - 1 do
        local runs, edges = {}, {}
        local tx = 0
        while tx < L.W do
            local c = LB.tileAt(L, tx, ty)
            local x0 = tx
            while tx < L.W and LB.tileAt(L, tx, ty) == c do
                tx = tx + 1
            end
            if c ~= LB.AIR then
                runs[#runs + 1] = { x0 = x0, x1 = tx - 1, tile = c }
            end
        end
        for x = 0, L.W - 1 do
            local exposed = LB.isSolid(LB.tileAt(L, x, ty))
                and not LB.isSolid(LB.tileAt(L, x, ty - 1))
            local last = edges[#edges]
            if exposed and last and last.x1 == x - 1 then
                last.x1 = x
            elseif exposed then
                edges[#edges + 1] = { x0 = x, x1 = x }
            end
        end
        lay.runs[ty] = runs
        lay.edges[ty] = edges
    end
    layouts[L] = lay
    return lay
end

local function drawTiles(lg, L, c0, c1)
    local T, lay = L.T, layout(L)
    for ty = 0, L.H - 1 do
        local y = ty * T
        for _, r in ipairs(lay.runs[ty]) do
            local x0, x1 = math.max(r.x0, c0), math.min(r.x1, c1)
            if x0 <= x1 then
                if r.tile == LB.GROUND then
                    lg.setColor(P.ground)
                    lg.rectangle("fill", x0 * T, y, (x1 - x0 + 1) * T, T)
                elseif r.tile == LB.PLATFORM then
                    lg.setColor(P.platform)
                    lg.rectangle("fill", x0 * T, y, (x1 - x0 + 1) * T, 3)
                else
                    for tx = x0, x1 do
                        local x = tx * T
                        lg.setColor(P.thorn)
                        lg.polygon("fill", x, y + T, x + T / 2, y + 2, x + T, y + T)
                        lg.setColor(P.thornLight)
                        lg.rectangle("fill", x + T / 2 - 1, y + 2, 1, 2)
                    end
                end
            end
        end
        lg.setColor(P.groundTop)
        for _, e in ipairs(lay.edges[ty]) do
            local x0, x1 = math.max(e.x0, c0), math.min(e.x1, c1)
            if x0 <= x1 then
                lg.rectangle("fill", x0 * T, y, (x1 - x0 + 1) * T, 1)
            end
        end
    end
end

local function drawLanterns(lg, world)
    local L = world.level
    for _, cp in ipairs(L.checkpoints) do
        lg.setColor(P.lanternOff)
        lg.rectangle("fill", cp.x + floor(cp.w / 2) - 1, cp.y + 4, 2, cp.h - 4)
        lg.setColor(cp.active and P.gold or P.lanternOff)
        lg.rectangle("fill", cp.x, cp.y, cp.w, 4)
        if cp.active then
            lg.setColor(P.goldLight)
            lg.rectangle("fill", cp.x + 2, cp.y + 1, cp.w - 4, 2)
        end
    end
    local g = L.goal
    local lit = world.status == "won"
    lg.setColor(P.lanternOff)
    lg.rectangle("fill", g.x + floor(g.w / 2) - 1, g.y + 10, 3, g.h - 10)
    lg.rectangle("fill", g.x, g.y, g.w, 10)
    lg.setColor(lit and P.goldLight or P.goldDark)
    lg.rectangle("fill", g.x + 2, g.y + 2, g.w - 4, 6)
end

local function drawEntities(lg, world)
    for i, e in ipairs(world.level.entities) do
        local x, y = floor(e.x), floor(e.y)
        if e.kind == "mote" and not e.taken then
            local bob = floor(math.sin((world.frame + i * 13) / 12) + 0.5)
            lg.setColor(P.gold)
            lg.rectangle("fill", x + 1, y + bob, e.w - 2, e.h)
            lg.rectangle("fill", x, y + 1 + bob, e.w, e.h - 2)
            lg.setColor(P.goldLight)
            lg.rectangle("fill", x + 2, y + 2 + bob, 1, 1)
        elseif e.enemy and e.alive then
            lg.setColor(P.shadow)
            if e.kind == "shade" then
                local flap = floor(world.frame / 6) % 2
                lg.rectangle("fill", x + 2, y + 1, e.w - 4, e.h - 2)
                lg.rectangle("fill", x, y + flap * 2, 2, 3)
                lg.rectangle("fill", x + e.w - 2, y + flap * 2, 2, 3)
            else
                lg.rectangle("fill", x, y + 1, e.w, e.h - 1)
                lg.rectangle("fill", x + 1, y, e.w - 2, 1)
            end
            lg.setColor(P.shadowEye)
            lg.rectangle("fill", e.vx < 0 and x + 2 or x + e.w - 3, y + 2, 1, 1)
        end
    end
end

local function drawPlayer(lg, world)
    local p = world.player
    if world.invuln > 0 and floor(world.frame / 4) % 2 == 0 then
        return
    end
    local ramp = RAMP[world.creatureId]
    local x, y = floor(p.x), floor(p.y)
    if p.dashT > 0 then
        lg.setColor(ramp[2][1], ramp[2][2], ramp[2][3], 0.35)
        lg.rectangle("fill", x - p.facing * 6, y, p.w, p.h)
    end
    if p.gliding then
        local flap = floor(world.frame / 5) % 2
        lg.setColor(ramp[3])
        lg.rectangle("fill", x - 3, y + 1 + flap, p.w + 6, 1)
    end
    lg.setColor(ramp[2])
    lg.rectangle("fill", x, y, p.w, p.h)
    lg.setColor(ramp[3])
    lg.rectangle("fill", x, y, p.w, 1)
    lg.setColor(ramp[1])
    lg.rectangle("fill", x, y + p.h - 1, p.w, 1)
    lg.setColor(P.ink)
    lg.rectangle("fill", p.facing > 0 and x + p.w - 2 or x + 1, y + 2, 1, 1)
end

local function drawHud(lg, world)
    for i = 1, config.hearts do
        lg.setColor(i <= world.hearts and P.gold or P.lanternOff)
        lg.rectangle("fill", 4 + (i - 1) * 7, 3, 5, 4)
    end
    local f = font.get("regular")
    lg.setFont(f)
    lg.setColor(P.gold)
    lg.print(strings.motes:format(world.motes, world.moteTotal), 30, 0)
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

function view.draw(world)
    local lg = love.graphics
    lg.clear(P.sky)
    local camX = floor(world.camera.x)
    local T = world.level.T
    local c0 = floor(camX / T)
    lg.push()
    lg.translate(-camX, 0)
    drawTiles(lg, world.level, c0, c0 + math.ceil(VW / T))
    drawLanterns(lg, world)
    drawEntities(lg, world)
    drawPlayer(lg, world)
    lg.pop()
    drawHud(lg, world)
    if world.status ~= "running" then
        drawEnd(world)
    end
    lg.setColor(1, 1, 1)
end

return view
