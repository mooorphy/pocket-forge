-- Lumen's scene flow (pure): title, level card, level, pause, win, game
-- over, final screen and credits, with a dithered fade between scenes,
-- the run (run.lua) and the records (records.lua). The instance in
-- init.lua steps it and carries out what it asks for: `sounds[1..
-- soundCount]` to play this step, the loops `song` and `ambience` (faded
-- out over `fadeOut` when replaced), `volume` and `muted` to apply when
-- `soundChanged`, `flush` to write the save.
--
-- Dev opts (level, checkpoint, at, boss, sheet) start straight in a level
-- without a card; without them the game starts at the title. A run from
-- the title plays levels.run in order and is the only kind that writes
-- records.
local engineConfig = require("src.config")
local config = require("src.game.config")
local levels = require("src.game.levels")
local World = require("src.game.world")
local Anim = require("src.game.anim")
local Fx = require("src.game.fx")
local Run = require("src.game.run")
local Records = require("src.game.records")
local Prologue = require("src.game.prologue")
local Volume = require("src.core.volume")

local floor = math.floor
local FPS, VW, VH = engineConfig.FPS, engineConfig.VW, engineConfig.VH
local DT = 1 / FPS
local F = config.flow

local Flow = {}
Flow.__index = Flow

Flow.PAUSE = { "resume", "sound", "restart", "credits", "title", "quit" }
Flow.OVER = { "retry", "title" }
-- One chime per logo letter as it lights on the title, rising.
Flow.LOGO_SOUNDS = { "logo1", "logo2", "logo3", "logo4", "logo5" }

-- Scenes that show a level's world (the snapshot is the world's).
local IN_LEVEL = { level = true, pause = true, win = true, over = true }

local DEV_OPTS = { "level", "checkpoint", "at", "boss", "sheet" }

local function devStart(opts)
    for _, k in ipairs(DEV_OPTS) do
        if opts[k] ~= nil then
            return true
        end
    end
    return false
end

-- 0..max and back, `v` px along the way.
local function pingPong(v, max)
    if max <= 0 then
        return 0
    end
    v = v % (2 * max)
    return v <= max and v or 2 * max - v
end

-- The last lantern before the arena: where a retry inside it starts.
local function arenaCheckpoint(w)
    local L, k = w.level, 0
    for i, cp in ipairs(L.checkpoints) do
        if cp.x < L.arena.x0 * L.T then
            k = i
        end
    end
    return k
end

-- opts: Game.new's opts. store: a save store (src/core/save.lua); empty
-- outside play mode, so nothing here may change gameplay.
function Flow.new(opts, store)
    local records = Records.new(store)
    local self = setmetatable({
        opts = opts,
        frame = 0,
        sceneFrame = 0,
        focus = 1,
        records = records,
        volume = records:volume(),
        muted = records:muted(),
        sounds = {},
        soundCount = 0,
        soundChanged = true,
        flush = false,
        titleLock = { x = 0, y = 0 },
    }, Flow)
    if devStart(opts) then
        local id = opts.level or config.defaultLevel
        self.run = Run.new(levels.run, Run.indexOf(levels.run, id), false)
        self.levelOpts = {
            checkpoint = opts.checkpoint,
            at = opts.at,
            row = opts.row,
            boss = opts.boss,
            hits = opts.hits,
        }
        self:startLevel(id)
    else
        self:toTitle()
    end
    return self
end

function Flow:setScene(name)
    self.scene, self.sceneFrame, self.focus = name, 0, 1
end

-- A dithered fade: `apply` switches the scene at full cover. Input waits
-- until the fade is gone.
function Flow:go(apply)
    if not self.fade then
        self.fade = { t = 0, apply = apply }
    end
end

-- 0 (clear) .. 1 (covered).
function Flow:fadeAmount()
    local f = self.fade
    if not f then
        return 0
    end
    return f.t <= F.fade and f.t / F.fade or (2 * F.fade - f.t) / F.fade
end

function Flow:sound(name)
    local n = self.soundCount + 1
    self.sounds[n], self.soundCount = name, n
end

-- The loops wanted now (names in src/game/songs.lua, nil for silence);
-- `fadeOut` (s) for the ones they replace. Pause leaves them on.
function Flow:music(song, ambience, fadeOut)
    self.song, self.ambience, self.fadeOut = song, ambience, fadeOut or F.musicFadeOut
end

local function ambienceOf(id)
    local look = levels.byId[id].look
    return look and look.ambience or F.ambience
end

function Flow:toTitle()
    self:setScene("title")
    self.run, self.anim, self.fx = nil, nil, nil
    self.world = World.new(levels.run[1], config.defaultCreature, {})
    self:panTitle()
    self:music("forest", ambienceOf(levels.run[1]))
end

function Flow:showCard()
    self:setScene("card")
    self.world, self.anim, self.fx, self.prologue = nil, nil, nil, nil
    self:music("forest", ambienceOf(self:runLevel()))
end

-- A level from its start (self.levelOpts), or from worldOpts (a retry
-- inside the arena).
function Flow:startLevel(id, worldOpts)
    self:setScene("level")
    self.world = World.new(id, config.defaultCreature, worldOpts or self.levelOpts)
    self.anim, self.fx = Anim.new(), Fx.new()
    self:music(self.world.beast and "boss" or "forest", ambienceOf(id))
end

-- The run's current level id (the card's level).
function Flow:runLevel()
    return self.run.ids[self.run.index]
end

function Flow:panTitle()
    local w, lock = self.world, self.titleLock
    lock.x = floor(pingPong(self.sceneFrame * F.titlePan / FPS, w.levelW - VW))
    lock.y = w.levelH - VH
    w.camera.lock = lock
    w.camera.x, w.camera.y = lock.x, lock.y
end

function Flow:menu(input, n)
    if input:pressed("down") then
        self.focus = self.focus % n + 1
        self:sound("menuMove")
    elseif input:pressed("up") then
        self.focus = (self.focus - 2) % n + 1
        self:sound("menuMove")
    end
end

function Flow:toggleMute()
    self.muted = not self.muted
    self.records:setMuted(self.muted)
    self.flush, self.soundChanged, self.toastFrame = true, true, self.frame
end

function Flow:setVolume(level)
    level = math.max(1, math.min(Volume.count(), level))
    if level ~= self.volume then
        self.volume = level
        self.records:setVolume(level)
        self.soundChanged = true
        self:sound("menuMove")
    end
end

-- The world's events as sounds, unless they happen well off screen.
function Flow:worldSounds(w)
    local cx, cy, m = w.camera.x, w.camera.y, F.soundMargin
    for i = 1, w.eventCount do
        local e = w.events[i]
        if e.x > cx - m and e.x < cx + VW + m and e.y > cy - m and e.y < cy + VH + m then
            self:sound(e.type)
        end
    end
end

-- The level's world, anim and effects for one step.
function Flow:stepWorld(input, animate)
    local w = self.world
    w:step(input, DT)
    if animate then
        self.anim:update(w, DT)
    end
    self.fx:update(w, DT)
    return w
end

-- What the level being played adds to the run's totals.
function Flow:current()
    local w = self.world
    if not (w and IN_LEVEL[self.scene]) then
        return nil
    end
    return { frames = Run.frames(w.time, FPS), motes = w.motes, total = w.moteTotal }
end

local scenes = {}

-- How many logo letters are lit `sceneFrame` frames into the title.
function Flow.logoLit(sceneFrame)
    local c = F.logo
    if sceneFrame < c.start then
        return 0
    end
    return math.min(#Flow.LOGO_SOUNDS, 1 + floor((sceneFrame - c.start) / c.step))
end

function scenes.title(self, input, live)
    self.world:demoStep(DT)
    self:panTitle()
    local lit = Flow.logoLit(self.sceneFrame)
    if lit > Flow.logoLit(self.sceneFrame - 1) then
        self:sound(Flow.LOGO_SOUNDS[lit])
    end
    if live and (input:pressed("confirm") or input:pressed("pause")) then
        self:sound("menuConfirm")
        self:go(function(s)
            s.run = Run.new(levels.run, 1, true)
            s:startPrologue()
        end)
    end
end

-- Level 1's world for the prologue: the camera on lantern 1 (light,
-- shadow) or the start (ember, call); lanterns lit only in the light;
-- every mote back for the light and the call, all gone in the ember. The
-- fox stands at the start.
function Flow:preparePanel()
    local p, w = self.prologue, self.world
    local onLantern = p.kind == "light" or p.kind == "shadow"
    local lock = self.titleLock
    lock.x, lock.y = onLantern and F.prologue.lanternX or 0, w.levelH - VH
    w.camera.lock = lock
    w.camera.x, w.camera.y = lock.x, lock.y
    for _, cp in ipairs(w.level.checkpoints) do
        cp.active = onLantern
    end
    for _, e in ipairs(w.level.entities) do
        if e.kind == "mote" then
            e.taken = p.kind == "ember"
        end
    end
    w.player.x = p.kind == "ember" and F.prologue.emberX or w.spawn.x
    p.beastX = lock.x + VW + 24
end

function Flow:startPrologue()
    self:setScene("prologue")
    self.prologue = Prologue.new()
    self.world = World.new(levels.run[1], config.defaultCreature, {})
    self:preparePanel()
    self:music("tale", F.ambience)
end

-- The beast drifts in from the right; motes and lanterns it passes go out.
function Flow:swallow()
    local p, w = self.prologue, self.world
    p.beastX = p.beastX - F.prologue.beastSpeed * DT
    for _, cp in ipairs(w.level.checkpoints) do
        if cp.active and cp.x > p.beastX then
            cp.active = false
        end
    end
    for _, e in ipairs(w.level.entities) do
        if e.kind == "mote" and not e.taken and e.x > p.beastX then
            e.taken = true
        end
    end
end

function Flow:nextPanel()
    if self.prologue:last() then
        self:go(Flow.showCard)
    else
        self:go(function(s)
            s.prologue:start(s.prologue.panel + 1)
            s:preparePanel()
        end)
    end
end

function scenes.prologue(self, input, live)
    local p = self.prologue
    self.world:demoStep(DT)
    if p:step() then
        self:sound("typeTick")
    end
    if p.kind == "shadow" then
        if p.t == 1 then
            self:sound("bossPhase")
        end
        self:swallow()
    elseif p.kind == "ember" and p.t == F.prologue.wakeAt then
        self:sound("wake")
    end
    if not live then
        return
    end
    if input:pressed("pause") then
        self:sound("menuConfirm")
        self:go(Flow.showCard)
    elseif input:pressed("confirm") then
        if p:typedAll() then
            self:nextPanel()
        else
            p:finishTyping()
        end
    elseif p:over() then
        self:nextPanel()
    end
end

function scenes.card(self, input, live)
    if
        live and (self.sceneFrame >= F.card or input:pressed("confirm") or input:pressed("pause"))
    then
        self:go(function(s)
            s.levelOpts = {}
            s:startLevel(s:runLevel())
        end)
    end
end

function scenes.level(self, input, live)
    if not live then
        return
    end
    if input:pressed("pause") then
        self:setScene("pause")
        self:sound("pause")
        return
    end
    local w = self:stepWorld(input, true)
    self:worldSounds(w)
    for i = 1, w.eventCount do
        local kind = w.events[i].type
        if kind == "doorShut" then
            self:music("boss", self.ambience)
        elseif kind == "bossDown" then
            self:music(nil, self.ambience, F.bossFadeOut)
        end
    end
    if w.status == "won" then
        self:setScene("win")
        self:music(nil, self.ambience)
    elseif w.status == "lost" then
        self:setScene("over")
        self:music(nil, self.ambience)
        self.arenaRetry = w.beast ~= nil
    end
end

function Flow:resume()
    self:setScene("level")
    self.flush = true
    self:sound("menuBack")
end

function scenes.pause(self, input, live)
    if not live then
        return
    end
    if input:pressed("back") or input:pressed("pause") then
        self:resume()
        return
    end
    self:menu(input, #Flow.PAUSE)
    local item = Flow.PAUSE[self.focus]
    if item == "sound" then
        if input:pressed("left") then
            self:setVolume(self.volume - 1)
        elseif input:pressed("right") then
            self:setVolume(self.volume + 1)
        elseif input:pressed("confirm") then
            self:setVolume(Volume.cycle(self.volume))
        end
    elseif input:pressed("confirm") then
        if item == "resume" then
            self:resume()
            return
        end
        self.flush = true
        self:sound("menuConfirm")
        if item == "restart" then
            self:go(function(s)
                s:startLevel(s.world.levelId)
            end)
        elseif item == "credits" then
            self:go(function(s)
                s.creditsBack = "pause"
                s:setScene("credits")
            end)
        elseif item == "title" then
            self:go(Flow.toTitle)
        else
            -- Play mode ends the game once the screen is covered (inst:wantsQuit()).
            self:go(function(s)
                s.quit = true
            end)
        end
    end
end

-- The win window opens: the level's result into the run and the records.
function Flow:openWin()
    local w = self.world
    local frames = Run.frames(w.time, FPS)
    self.run:finish(frames, w.motes, w.moteTotal)
    self.newBest = self.records:submit(w.levelId, frames, w.motes, self.run.fromTitle)
    self.flush = self.flush or self.run.fromTitle
    self:sound("win")
end

-- The final screen: the run's totals and its records.
function Flow:openFinal()
    self:setScene("final")
    local frames, motes, total = self.run:totals()
    self.totals = { frames = frames, motes = motes, total = total }
    self.newBestRun = self.records:submit("run", frames, motes, self.run.fromTitle)
    self.flush = self.flush or self.run.fromTitle
    self.world, self.anim, self.fx = nil, nil, nil
    self:sound("final")
    self:music("forest", F.ambience)
end

function scenes.win(self, input, live)
    self:stepWorld(input, true)
    if self.sceneFrame == F.winDelay then
        self:openWin()
    end
    if not (live and self.sceneFrame > F.winDelay and input:pressed("confirm")) then
        return
    end
    self:sound("menuConfirm")
    if self.run:nextId() then
        self:go(function(s)
            s.run:advance()
            s:showCard()
        end)
    elseif self.run.index then
        self:go(Flow.openFinal)
    else
        self:go(Flow.toTitle)
    end
end

function scenes.over(self, input, live)
    self:stepWorld(input, false)
    if not live or self.sceneFrame < F.overDelay then
        return
    end
    self:menu(input, #Flow.OVER)
    if not input:pressed("confirm") then
        return
    end
    self:sound("menuConfirm")
    if Flow.OVER[self.focus] == "title" then
        self:go(Flow.toTitle)
        return
    end
    local w = self.world
    if self.arenaRetry then
        local opts = { checkpoint = arenaCheckpoint(w), carry = w:carry() }
        self:go(function(s)
            s:startLevel(w.levelId, opts)
        end)
    else
        self:go(function(s)
            s:startLevel(w.levelId)
        end)
    end
end

function scenes.final(self, input, live)
    if live and input:pressed("confirm") then
        self:sound("menuConfirm")
        self:go(function(s)
            s.creditsBack = "title"
            s:setScene("credits")
        end)
    end
end

function scenes.credits(self, input, live)
    if not (live and (input:pressed("confirm") or input:pressed("back"))) then
        return
    end
    self:sound("menuBack")
    if self.creditsBack == "pause" then
        self:go(function(s)
            s:setScene("pause")
            s.focus = 4
        end)
    else
        self:go(Flow.toTitle)
    end
end

function Flow:step(input)
    self.frame = self.frame + 1
    self.soundCount = 0
    if input:pressed("mute") then
        self:toggleMute()
    end
    local fade = self.fade
    if fade then
        fade.t = fade.t + 1
        if fade.t == F.fade then
            fade.apply(self)
        end
        if fade.t >= 2 * F.fade then
            self.fade = nil
        end
    end
    scenes[self.scene](self, input, fade == nil)
    self.sceneFrame = self.sceneFrame + 1
end

-- Focus lost: a running level pauses.
function Flow:interrupt()
    if self.scene == "level" and not self.fade then
        self:setScene("pause")
    end
end

function Flow:snapshot()
    local s
    if IN_LEVEL[self.scene] then
        s = self.world:snapshot()
    else
        s = { status = "running" }
    end
    s.frame, s.scene = self.frame, self.scene
    if self.scene == "prologue" then
        s.panel = self.prologue.panel
    end
    if self.run then
        local frames, motes = self.run:totals(self:current())
        s.run = { index = self.run.index, frames = frames, motes = motes }
    end
    return s
end

function Flow:recordOpts()
    if IN_LEVEL[self.scene] then
        local w = self.world
        return { level = w.levelId, checkpoint = w.checkpoint }
    end
    return {}
end

return Flow
