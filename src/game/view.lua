-- Draws the stub world (LÖVE-facing). Sprites are generated from the
-- palette into one atlas at load time.
local config = require("src.game.config")
local P = require("src.game.palette")
local strings = require("src.game.strings")
local engineConfig = require("src.config")
local atlas = require("src.engine.render.atlas")
local pixel = require("src.engine.render.pixel")
local font = require("src.engine.render.font")

local view = {}

local sheet, fieldDots

-- Rounded square, lit from the top left, with an eye looking right.
local function playerSprite()
    local s = config.player.size
    local img = pixel.image(s, s)
    for y = 0, s - 1 do
        for x = 0, s - 1 do
            local corner = (x == 0 or x == s - 1) and (y == 0 or y == s - 1)
            if not corner then
                local tone = P.player
                if x + y <= 2 then
                    tone = P.playerLight
                elseif x == s - 1 or y == s - 1 then
                    tone = P.playerDark
                end
                img.set(x, y, tone)
            end
        end
    end
    img.set(4, 2, P.bg)
    img.set(4, 3, P.bg)
    return img.data
end

-- Diamond with a bright core.
local function moteSprite()
    local s = config.motes.size
    local c = math.floor(s / 2)
    local img = pixel.image(s, s)
    for y = 0, s - 1 do
        for x = 0, s - 1 do
            local d = math.abs(x - c) + math.abs(y - c)
            if d == 0 then
                img.set(x, y, P.moteLight)
            elseif d == 1 then
                img.set(x, y, P.mote)
            elseif d == 2 then
                img.set(x, y, P.moteDark)
            end
        end
    end
    return img.data
end

function view.load()
    sheet = atlas.build({
        { name = "player", data = playerSprite() },
        { name = "mote", data = moteSprite() },
    })
    -- Faint dot grid on the field, drawn as one batched points call.
    fieldDots = {}
    local f = config.field
    for y = f.y + 4, f.y + f.h - 1, 8 do
        for x = f.x + 4, f.x + f.w - 1, 8 do
            fieldDots[#fieldDots + 1] = x + 0.5
            fieldDots[#fieldDots + 1] = y + 0.5
        end
    end
end

local function drawField(lg)
    local f = config.field
    lg.setColor(P.field)
    lg.rectangle("fill", f.x, f.y, f.w, f.h)
    lg.setColor(P.fieldDot)
    lg.points(fieldDots)
    lg.setColor(P.border)
    lg.rectangle("line", f.x - 0.5, f.y - 0.5, f.w + 1, f.h + 1)
    for _, w in ipairs(config.walls) do
        lg.setColor(P.wall)
        lg.rectangle("fill", w.x, w.y, w.w, w.h)
        lg.setColor(P.wallLight)
        lg.rectangle("fill", w.x, w.y, w.w, 1)
    end
end

local function drawActors(lg, world)
    lg.setColor(1, 1, 1)
    for i, m in ipairs(world.motes) do
        if not m.taken then
            local bob = math.floor(math.sin((world.frame + i * 20) / 10) + 0.5)
            lg.draw(sheet.image, sheet.quads.mote, m.x, m.y + bob)
        end
    end
    if world.dashT > 0 then
        lg.setColor(1, 1, 1, 0.35)
        local back = config.player.dashSpeed / engineConfig.FPS * 2
        lg.draw(
            sheet.image,
            sheet.quads.player,
            math.floor(world.x - world.faceX * back),
            math.floor(world.y - world.faceY * back)
        )
        lg.setColor(1, 1, 1)
    end
    lg.draw(sheet.image, sheet.quads.player, math.floor(world.x), math.floor(world.y))
end

local function drawHud(lg, world)
    local f = font.get("regular")
    lg.setFont(f)
    lg.setColor(P.text)
    lg.print(strings.motes:format(world.score, #world.motes), 4, 2)
    local t = strings.time:format(math.ceil(world:timeLeft()))
    lg.setColor(world:timeLeft() < 5 and P.mote or P.text)
    lg.print(t, engineConfig.VW - 4 - f:getWidth(t), 2)
end

local function drawEnd(lg, world)
    local title = world.status == "won" and strings.won or strings.lost
    local w, h = 150, 34
    local x, y = math.floor((engineConfig.VW - w) / 2), math.floor((engineConfig.VH - h) / 2)
    lg.setColor(P.panel)
    lg.rectangle("fill", x, y, w, h)
    lg.setColor(P.border)
    lg.rectangle("line", x + 0.5, y + 0.5, w - 1, h - 1)
    lg.setFont(font.get("bold"))
    lg.setColor(world.status == "won" and P.mote or P.text)
    lg.printf(title, x, y + 7, w, "center")
    lg.setFont(font.get("regular"))
    lg.setColor(P.dim)
    lg.printf(strings.again, x, y + 19, w, "center")
end

function view.draw(world)
    local lg = love.graphics
    lg.clear(P.bg)
    drawField(lg)
    drawActors(lg, world)
    drawHud(lg, world)
    if world.status ~= "running" then
        drawEnd(lg, world)
    end
    lg.setColor(1, 1, 1)
end

return view
