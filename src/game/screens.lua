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

local function drawTitle(flow)
    view.draw(flow.world, nil, nil, TITLE_VIEW)
    shadowed(
        strings.title,
        36 - ui.BIG_CAP_OFFSET - floor(ui.BIG_CAP_HEIGHT / 2),
        P.ui.accent,
        "big"
    )
    if blink(flow, 30) then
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

local function drawCredits()
    love.graphics.clear(P.ink)
    ui.centered(strings.title, 18 - ui.BIG_CAP_OFFSET, P.ui.accent, "big")
    for i, line in ipairs(strings.creditLines) do
        ui.centered(line, 44 + (i - 1) * 10 - ui.CAP_OFFSET, P.ui.text)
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
