-- Draws the flow's scenes (src/game/flow.lua): the title over level 1,
-- level cards, the level with its pause, win and game over windows, the
-- final screen, credits, the mute toast and the dithered fade. Reads the
-- flow, never changes it. Blinks follow the flow's frame counter.
local engineConfig = require("src.config")
local config = require("src.game.config")
local P = require("src.game.palette")
local strings = require("src.game.strings")
local levels = require("src.game.levels")
local Flow = require("src.game.flow")
local Volume = require("src.core.volume")
local view = require("src.game.view")
local logoArt = require("src.game.art.logo")
local creatures = require("src.game.art.creatures")
local beastArt = require("src.game.art.beast")
local ui = require("src.engine.ui.widgets")
local fade = require("src.engine.ui.fade")

local floor = math.floor
local VW, VH, FPS = engineConfig.VW, engineConfig.VH, engineConfig.FPS
local F = config.flow

local screens = {}

local CX = floor(VW / 2)
local LINE = ui.CAP_HEIGHT + 5 -- px between stat rows
local TITLE_POOLS = { { "great", CX, 36 } }
local TITLE_VIEW = { hud = false, player = false, pools = TITLE_POOLS }

-- Whole frames as m:ss.cc.
local function exact(frames)
    local s = floor(frames / FPS)
    return strings.timeExact:format(floor(s / 60), s % 60, floor((frames % FPS) * 100 / FPS))
end

local function blink(flow, period)
    return floor(flow.frame / period) % 2 == 0
end

-- Text with a 1 px ink shadow, for text over the level.
local function shadowed(s, y, color, kind)
    ui.centered(s, y + 1, P.ui.ink, kind, CX + 1)
    ui.centered(s, y, color, kind)
end

-- A stat row inside a window: label left, value right of the middle, a
-- NEW chip after it when the result beat the record.
local function statRow(x, w, y, label, value, isNew)
    ui.text(label, x + 10, y - ui.CAP_OFFSET, P.ui.dim)
    local vx = x + w - 46 - ui.width(value)
    ui.text(value, vx, y - ui.CAP_OFFSET, P.ui.text)
    if isNew then
        ui.chip(strings.newBest, x + w - 24, y - 2)
    end
end

local LOGO_W = logoArt.wordWidth()
local LOGO_X = floor((VW - LOGO_W) / 2)
-- Directions sparkles fly in when a letter lights.
local SPARKS = { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 }, { 0, -1.4 }, { 0, 1.4 } }
local FOX_FEET = creatures.feet("fox")
local FOX_IDLE = creatures.count("fox", "idle")

-- The wordmark with its top left at x, top: the first `lit` letters in
-- gold, the rest dark iron; the glow grows with the lit letters and
-- breathes; a mote bobs over the U, the fox sits on the N; a letter that
-- just lit (`since`: frames since the reveal started) throws sparkles.
local function drawLogo(x, top, lit, frame, since)
    local lg = love.graphics
    if lit > 0 then
        local k = lit / #logoArt.WORD
        lg.setColor(1, 1, 1, (0.18 + 0.05 * math.sin(frame / 40)) * k)
        view.centred("logo_glow", x + LOGO_W / 2, top + logoArt.SPRITE_H / 2)
        lg.setColor(1, 1, 1)
    end
    local centres, lx = {}, x
    for i, ch in ipairs(logoArt.WORD) do
        view.sprite(logoArt.name(ch, i <= lit), lx, top)
        centres[i] = lx + floor(logoArt.width(ch) / 2)
        lx = lx + logoArt.width(ch) + logoArt.GAP
    end
    if lit >= 2 then
        local bob = floor(math.sin(frame / 14) * 1.5 + 0.5)
        local twinkle = floor(frame / 20) % 4 == 0 and 2 or 1
        view.centred("mote_" .. twinkle, centres[2], top - 7 + bob)
    end
    local fox = creatures.name("fox", "idle", floor(frame / 24) % FOX_IDLE + 1)
    view.sprite(fox, centres[5] - FOX_FEET.x, top - FOX_FEET.y)
    local c = F.logo
    for i = 1, lit do
        local t = since - (c.start + (i - 1) * c.step)
        if t >= 0 and t < c.sparkle then
            local r = 4 + t * 0.9
            local name = t < c.sparkle / 2 and "spark_1" or "spark_2"
            for _, d in ipairs(SPARKS) do
                view.centred(name, centres[i] + d[1] * r, top + 11 + d[2] * r * 0.7)
            end
        end
    end
end

local function drawTitle(flow)
    view.draw(flow.world, nil, nil, TITLE_VIEW)
    local lit = Flow.logoLit(flow.sceneFrame)
    drawLogo(LOGO_X, 18, lit, flow.frame, flow.sceneFrame)
    if lit == #logoArt.WORD and blink(flow, 30) then
        shadowed(strings.pressA, 62 - ui.CAP_OFFSET, P.ui.text)
    end
    local best = flow.records:best("run")
    if best.time then
        local s = strings.bestRun:format(exact(best.time))
        shadowed(s, VH - 12 - ui.CAP_OFFSET, P.ui.dim)
    end
end

local function drawCard(flow)
    love.graphics.clear(P.ink)
    local run, id = flow.run, flow:runLevel()
    ui.centered(strings.levelOf:format(run.index, #run.ids), 52 - ui.CAP_OFFSET, P.ui.dim)
    ui.centered(strings.levels[id], 68 - ui.BIG_CAP_OFFSET, P.ui.accent, "big")
    view.centred("mote_1", CX, 96)
    local best = flow.records:best(id)
    if best.time then
        local motes = strings.motes:format(best.motes or 0, levels.moteCount(id))
        ui.centered(strings.best:format(exact(best.time), motes), 112 - ui.CAP_OFFSET, P.ui.dim)
    end
end

local function drawPause(flow)
    ui.overlay(0.55)
    local items = {}
    for i, key in ipairs(Flow.PAUSE) do
        items[i] = strings[key == "title" and "toTitle" or key]
    end
    -- The volume pips follow SOUND, so the pair stays centred.
    local pipsMax = Volume.count() - 1
    local pipsW = pipsMax * 5 - 2
    local space = math.max(1, ui.width(" "))
    items[2] = strings.sound .. (" "):rep(math.ceil((pipsW + 4) / space))
    local w, h = 132, 30 + ui.menuHeight(#items)
    local x, y = floor((VW - w) / 2), floor((VH - h) / 2)
    ui.window(x, y, w, h)
    ui.centered(strings.paused, y + 8 - ui.CAP_OFFSET, P.ui.accent, "bold")
    local my = y + 22
    ui.menu(items, flow.focus, CX, my, flow.frame)
    local sx = floor(CX - ui.width(items[2]) / 2) + ui.width(strings.sound) + 4
    ui.pips(sx, my + ui.CAP_HEIGHT + 4, flow.volume - 1, pipsMax)
end

local function drawWin(flow)
    if flow.sceneFrame <= F.winDelay then
        return
    end
    local w, world, best = 160, flow.world, flow.newBest
    local rows = flow.run.index and 3 or 2
    local h = 34 + rows * LINE
    local x, y = floor((VW - w) / 2), floor((VH - h) / 2)
    ui.window(x, y, w, h)
    ui.centered(strings.won, y + 8 - ui.CAP_OFFSET, P.ui.accent, "bold")
    local frames = flow.run.results[flow.run.index or 0]
    frames = frames and frames.frames or floor(world.time * FPS + 0.5)
    local ry = y + 21
    statRow(x, w, ry, strings.timeLabel, exact(frames), best.time)
    statRow(
        x,
        w,
        ry + LINE,
        strings.motesLabel,
        strings.motes:format(world.motes, world.moteTotal),
        best.motes
    )
    if flow.run.index then
        local runFrames = flow.run:totals()
        statRow(x, w, ry + 2 * LINE, strings.runLabel, exact(runFrames), false)
    end
    if blink(flow, 30) then
        ui.centered(strings.continue, y + h - 10 - ui.CAP_OFFSET, P.ui.dim)
    end
end

local function drawOver(flow)
    if flow.sceneFrame < F.overDelay then
        return
    end
    local items = { strings.retry, strings.toTitle }
    local w = 140
    local h = 30 + ui.menuHeight(#items) + (flow.arenaRetry and 10 or 0)
    local x, y = floor((VW - w) / 2), floor((VH - h) / 2)
    ui.window(x, y, w, h)
    ui.centered(strings.lost, y + 8 - ui.CAP_OFFSET, P.ui.text, "bold")
    ui.menu(items, flow.focus, CX, y + 22, flow.frame)
    if flow.arenaRetry then
        ui.centered(strings.arenaRetry, y + h - 10 - ui.CAP_OFFSET, P.ui.dim)
    end
end

local function drawFinal(flow)
    love.graphics.clear(P.ink)
    love.graphics.setColor(1, 1, 1, 0.5)
    view.centred("glow_great_" .. (floor(flow.frame / 9) % 2 + 1), CX, 54)
    love.graphics.setColor(1, 1, 1)
    view.centred("great_on_" .. (floor(flow.frame / 9) % 2 + 1), CX, 54)
    ui.centered(strings.final, 22 - ui.CAP_OFFSET, P.ui.accent, "bold")
    local t, best = flow.totals, flow.newBestRun
    local w = 160
    local x = floor((VW - w) / 2)
    statRow(x, w, 88, strings.timeLabel, exact(t.frames), best.time)
    statRow(x, w, 88 + LINE, strings.motesLabel, strings.motes:format(t.motes, t.total), best.motes)
    if blink(flow, 30) then
        ui.centered(strings.continue, VH - 18 - ui.CAP_OFFSET, P.ui.dim)
    end
end

-- The prologue's nights: the light panel bright, the shadow panel
-- stepping down to the abyss as the beast comes in, the ember in the
-- abyss, the call under the normal night.
local SHADOW_NIGHTS = { "lamp2", "lamp1", "night", "dark1", "dark2", "dark3", "abyss" }
local PANEL_NIGHT = { light = "lamp2", ember = "abyss", call = "night" }
local PROLOGUE_VIEW = { hud = false }
local foxPose = {
    anim = "idle",
    frame = 1,
    ghost = function()
        return nil
    end,
}
local MAIN_FLOOR_ROW = 33 -- level 1's main path, where the beast floats

local function prologueNight(p, camX)
    if p.kind ~= "shadow" then
        return P[PANEL_NIGHT[p.kind]]
    end
    local travelled = camX + VW + 24 - p.beastX
    local k = math.max(0, math.min(1, travelled / (VW - 40)))
    return P[SHADOW_NIGHTS[1 + floor(k * (#SHADOW_NIGHTS - 1) + 0.5)]]
end

local function drawPrologue(flow)
    local p, w = flow.prologue, flow.world
    local camX, camY = w.camera.x, w.camera.y
    local asleep = p.kind == "ember" and p.t < F.prologue.wakeAt
    foxPose.anim = asleep and "crouch" or "idle"
    foxPose.frame = asleep and 1 or floor(flow.frame / 24) % FOX_IDLE + 1
    local o = PROLOGUE_VIEW
    o.player = p.kind == "ember" or p.kind == "call"
    o.night = prologueNight(p, camX)
    o.creaturePool = asleep and "creatureDark" or nil
    view.draw(w, foxPose, nil, o)
    if p.kind == "shadow" then
        local b = config.boss
        local k = floor(flow.frame / 8) % beastArt.count("float") + 1
        local y = MAIN_FLOOR_ROW * config.T - b.h - b.hover - camY
        view.anchored(
            beastArt.name("float", k),
            beastArt.FEET,
            p.beastX - b.w / 2 - camX,
            y,
            b.w,
            b.h,
            -1
        )
    end
    ui.fill(0, VH - 38, VW, 38, P.ui.ink, 0.7)
    local left = p.typed
    for i, line in ipairs(p:lines()) do
        local shown = line:sub(1, math.max(0, math.min(#line, left)))
        left = left - #line
        local x = CX - floor(ui.width(line) / 2)
        ui.text(shown, x, VH - 31 + (i - 1) * 12 - ui.CAP_OFFSET, P.ui.text)
    end
    ui.text(strings.skip, VW - 4 - ui.width(strings.skip), 3 - ui.CAP_OFFSET + 2, P.ui.dim)
end

local function drawCredits(flow)
    love.graphics.clear(P.ink)
    drawLogo(LOGO_X, 12, #logoArt.WORD, flow.frame, math.huge)
    for i, line in ipairs(strings.creditLines) do
        ui.centered(line, 50 + (i - 1) * 10 - ui.CAP_OFFSET, P.ui.text)
    end
    ui.centered(strings.back, VH - 14 - ui.CAP_OFFSET, P.ui.dim)
end

local function drawLevel(flow)
    view.draw(flow.world, flow.anim, flow.fx)
end

local DRAW = {
    title = drawTitle,
    card = drawCard,
    level = drawLevel,
    pause = function(flow)
        drawLevel(flow)
        drawPause(flow)
    end,
    win = function(flow)
        drawLevel(flow)
        drawWin(flow)
    end,
    over = function(flow)
        drawLevel(flow)
        drawOver(flow)
    end,
    final = drawFinal,
    credits = drawCredits,
    prologue = drawPrologue,
}

function screens.draw(flow)
    DRAW[flow.scene](flow)
    if flow.toastFrame and flow.frame - flow.toastFrame < F.toast then
        ui.chip(flow.muted and strings.soundOff or strings.soundOn, CX, 16)
    end
    fade.draw(flow:fadeAmount())
    love.graphics.setColor(1, 1, 1)
end

return screens
