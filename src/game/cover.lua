-- Lumen's cover for the Ports menu box (Game.catalogue.box): the lit
-- wordmark over the night forest, the shadow beast looming behind, the fox
-- by a lantern on the ground with a trail of motes ahead. The forest, ground and motes are drawn 1:1, the beast and the
-- fox with its lantern larger, like a poster. Lit through its own light
-- map like a level; drawn into the engine's cover canvas (config.catalogue).
local engineConfig = require("src.config")
local P = require("src.game.palette")
local view = require("src.game.view")
local tiles = require("src.game.art.tiles")
local light = require("src.game.art.light")
local logoArt = require("src.game.art.logo")
local creatures = require("src.game.art.creatures")

local cover = {}

local floor = math.floor
local C = engineConfig.catalogue
local W, H = C.coverW, C.coverH
local T = 8
local GROUND = H - 3 * T -- the surface row's top
local HERO = 2 -- scale of the fox and its lantern
local LANTERN = { x = 22, w = 10, h = 18 } -- x: centre
local FOX_X = 58
local BEAST = { x = 76, y = 86, scale = 3, alpha = 0.8 } -- centre
local MOTES = { { 84, 156 }, { 96, 150 }, { 108, 146 }, { 120, 144 }, { 132, 145 } }
local FIREFLIES = { { 12, 120 }, { 132, 132 }, { 16, 70 }, { 128, 60 }, { 100, 156 } }
local DECO = { [1] = "tuft", [5] = "fern", [10] = "shroom", [13] = "tuft2", [16] = "tuft" }

local lightCanvas

local function scaled(name, x, y, s)
    local lg = love.graphics
    lg.push()
    lg.translate(x, y)
    lg.scale(s)
    view.sprite(name, 0, 0)
    lg.pop()
end

local function scaledCentred(name, cx, cy, s)
    local lg = love.graphics
    lg.push()
    lg.translate(cx, cy)
    lg.scale(s)
    view.centred(name, 0, 0)
    lg.pop()
end

local function ground()
    for tx = 0, W / T - 1 do
        local v = tx % tiles.VARIANTS + 1
        view.sprite(tiles.groundName(tiles.TOP, 0, v, false), tx * T, GROUND)
        for depth = 1, 2 do
            view.sprite(tiles.groundName(0, depth, v, false), tx * T, GROUND + depth * T)
        end
        if DECO[tx] then
            view.sprite("deco_" .. DECO[tx], tx * T, GROUND - T)
        end
    end
end

local function heroes()
    scaled("lantern_on_1", LANTERN.x - LANTERN.w, GROUND - LANTERN.h * HERO, HERO)
    local feet = creatures.feet("fox")
    scaled(creatures.name("fox", "idle", 1), FOX_X - feet.x * HERO, GROUND - feet.y * HERO, HERO)
end

local function lights()
    local lg = love.graphics
    local target = lg.getCanvas()
    lg.setCanvas(lightCanvas)
    local night = P.night
    lg.clear(night[1], night[2], night[3], 1)
    lg.setBlendMode("lighten", "premultiplied")
    scaledCentred(light.name("lantern"), LANTERN.x, GROUND - 26, 1.5)
    scaledCentred(light.name("creature"), FOX_X, GROUND - 10, 1.5)
    for _, m in ipairs(MOTES) do
        view.centred(light.name("mote"), m[1], m[2])
    end
    for _, f in ipairs(FIREFLIES) do
        view.centred(light.name("firefly"), f[1], f[2])
    end
    lg.setCanvas(target)
    lg.setBlendMode("multiply", "premultiplied")
    lg.draw(lightCanvas, 0, 0)
    lg.setBlendMode("alpha")
end

local function wordmark(top)
    local w = logoArt.wordWidth()
    local x = floor((W - w) / 2)
    local lg = love.graphics
    lg.setColor(1, 1, 1, 0.3)
    view.centred("logo_glow", x + w / 2, top + logoArt.SPRITE_H / 2)
    lg.setColor(1, 1, 1)
    for _, ch in ipairs(logoArt.WORD) do
        view.sprite(logoArt.name(ch, true), x, top)
        x = x + logoArt.width(ch) + logoArt.GAP
    end
end

-- Draws the cover into the current canvas (W x H).
function cover.draw()
    local lg = love.graphics
    lightCanvas = lightCanvas or lg.newCanvas(W, H)
    lg.clear(P.ink)
    lg.setColor(1, 1, 1)
    view.backdrop("forest", H)
    lg.setColor(1, 1, 1, BEAST.alpha)
    scaledCentred("beast_float_1", BEAST.x, BEAST.y, BEAST.scale)
    lg.setColor(1, 1, 1)
    ground()
    heroes()
    for i, m in ipairs(MOTES) do
        view.centred("mote_" .. (i % 2 + 1), m[1], m[2])
    end
    for i, f in ipairs(FIREFLIES) do
        view.centred("firefly_" .. (i % 2 + 1), f[1], f[2])
    end
    lights()
    scaledCentred("beast_eyes_1", BEAST.x, BEAST.y, BEAST.scale)
    wordmark(8)
end

return cover
