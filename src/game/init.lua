-- Lumen: implements the game contract (docs/contract.md) on top of the pure
-- world in world.lua and the drawing in view.lua. Phase B: starts straight
-- in a level; the title and the run arrive in phase E.
--
-- opts: level (default config.defaultLevel), checkpoint (start at that
-- checkpoint, 1-based), at (start on the floor of that tile column; for
-- scenes and `make run`), row (with at: the first floor at or below that
-- row), sheet (draw the sprite sheet instead).
local engineConfig = require("src.config")
local config = require("src.game.config")
local World = require("src.game.world")
local Anim = require("src.game.anim")
local Fx = require("src.game.fx")
local view = require("src.game.view")
local sounds = require("src.game.sounds")
local sfx = require("src.engine.audio.sfx")

local Game = {}

-- Append only: the order is the replay bitmask.
Game.actions = {
    { "left", "left" },
    { "right", "right" },
    { "up", "up" },
    { "down", "down" },
    { "jump", "a" },
    { "ability", "b" },
    { "pause", "start" },
    { "confirm", "a" },
    { "back", "b" },
    { "mute", "select" },
}

local Instance = {}
Instance.__index = Instance

local DT = 1 / engineConfig.FPS

local function newWorld(opts, checkpoint)
    return World.new(opts.level or config.defaultLevel, config.defaultCreature, {
        checkpoint = checkpoint,
        at = opts.at,
        row = opts.row,
        boss = opts.boss,
        hits = opts.hits,
    })
end

-- After a game over: the level start, or inside the arena its entrance
-- with the motes and the time so far (phase E puts this behind Retry).
local function retryWorld(opts, w)
    if w.status == "lost" and w.beast then
        return World.new(
            w.levelId,
            config.defaultCreature,
            { checkpoint = w.checkpoint, carry = w:carry() }
        )
    end
    return newWorld(opts)
end

function Game.new(_, opts)
    opts = opts or {}
    return setmetatable({
        opts = opts,
        world = newWorld(opts, opts.checkpoint),
        anim = Anim.new(),
        fx = Fx.new(),
    }, Instance)
end

function Game.load()
    view.load()
    sfx.load(sounds)
end

function Instance:step(input)
    local w = self.world
    if w.status ~= "running" then
        if input:pressed("confirm") or input:pressed("pause") then
            self.world, self.anim, self.fx = retryWorld(self.opts, w), Anim.new(), Fx.new()
        end
        return
    end
    w:step(input, DT)
    self.anim:update(w, DT)
    self.fx:update(w, DT)
    for i = 1, w.eventCount do
        sfx.play(w.events[i].type)
    end
end

function Instance:snapshot()
    return self.world:snapshot()
end

function Instance:draw()
    if self.opts.sheet then
        view.drawSheet(type(self.opts.sheet) == "string" and self.opts.sheet or nil)
    else
        view.draw(self.world, self.anim, self.fx)
    end
end

function Instance:recordOpts()
    local w = self.world
    return { level = w.levelId, checkpoint = w.checkpoint }
end

-- Test level at a checkpoint.
local function cp(k)
    return { level = "test", checkpoint = k }
end

-- Level 1 on the topmost floor of a tile column, or with `row` on the
-- first floor at or below it (row 30 reaches the main path under the
-- canopy).
local function edge(at, row)
    return { level = "edge", at = at, row = row }
end

-- Level 2 likewise; `row` picks a gallery or cavern under a column.
local function roots(at, row)
    return { level = "roots", at = at, row = row }
end

-- Level 3 likewise; `row` picks a crown or the crossing under a column.
local function grove(at, row)
    return { level = "grove", at = at, row = row }
end

-- Level 3's arena with the fight on in that phase.
local function bossFight(phase)
    return { level = "grove", boss = phase }
end

-- Hops from the arena start onto the left ledge, where a charge passes
-- underneath.
local function onLedge(t)
    t.hold("right", 0, 14)
    t.hold("jump", 0, 20)
end

-- From the ledge, steps off onto the dazed beast's back.
local function stompFromLedge(t)
    onLedge(t)
    t.hold("left", 250, 256)
end

local lastHitOpts = { level = "grove", boss = 2, hits = 2 }

-- Phase 2 with two hits landed: to the right wall, up onto the right
-- ledge before the first low sweep passes under it, then off its end onto
-- the open beast for the last hit.
local function lastHit(t)
    t.hold("right", 0, 112)
    t.hold("jump", 116, 136)
    t.hold("left", 116, 129)
    t.hold("right", 190, 200)
end

-- 0..max and back at `speed` px per frame.
local function pingPong(frame, speed, max)
    if max <= 0 then
        return 0
    end
    local v = (frame * speed) % (2 * max)
    return v <= max and v or 2 * max - v
end

-- Sweeps the camera across a whole level and back, and up and down at
-- half the speed for levels taller than the screen.
local function sweep(name, level)
    local lock = { x = 0, y = 0 }
    return {
        name = name,
        frames = 600,
        opts = { level = level },
        drive = function(inst, frame)
            local w = inst.world
            lock.x = pingPong(frame, 2, w.levelW - engineConfig.VW)
            lock.y = pingPong(frame, 1, w.levelH - engineConfig.VH)
            w.camera.lock = lock
            w.camera.x, w.camera.y = lock.x, lock.y
        end,
    }
end

Game.scenes = {
    { name = "sheet", opts = { sheet = true }, frames = 1 },
    { name = "sheet_beast", opts = { sheet = "beast" }, frames = 1 },
    { name = "edge_start", opts = { level = "edge" }, frames = 1 },
    { name = "edge_stack", opts = edge(56), frames = 1 },
    { name = "edge_canopy_a", opts = edge(76), frames = 1 },
    { name = "edge_pods", opts = edge(78), frames = 40 },
    { name = "edge_crawler", opts = edge(79, 30), frames = 1 },
    { name = "edge_thorn_shade", opts = edge(87, 30), frames = 1 },
    { name = "edge_lantern", opts = { level = "edge", checkpoint = 1 }, frames = 1 },
    {
        name = "edge_dash",
        opts = edge(122),
        frames = 33,
        input = function(t)
            t.hold("right", 0, 32)
            t.hold("jump", 12, 32)
            t.press("ability", 26)
        end,
    },
    {
        name = "edge_duck",
        opts = edge(139),
        frames = 60,
        input = function(t)
            t.hold("down", 0, 59)
        end,
    },
    { name = "edge_lift", opts = edge(149), frames = 200 },
    { name = "edge_canopy_b", opts = edge(158), frames = 1 },
    {
        name = "edge_crumble",
        opts = edge(185),
        frames = 40,
        input = function(t)
            t.hold("right", 0, 39)
            t.hold("jump", 8, 9)
        end,
    },
    { name = "edge_cache", opts = edge(217), frames = 1 },
    { name = "edge_ferry", opts = edge(167), frames = 150 },
    { name = "edge_lantern2", opts = { level = "edge", checkpoint = 2 }, frames = 1 },
    { name = "edge_pit_shade", opts = edge(245), frames = 1 },
    { name = "edge_bridge", opts = edge(264), frames = 1 },
    { name = "edge_goal", opts = edge(323), frames = 1 },
    {
        name = "edge_won",
        opts = edge(324),
        frames = 60,
        input = function(t)
            t.hold("right", 0, 59)
        end,
    },
    { name = "roots_start", opts = { level = "roots" }, frames = 1 },
    { name = "roots_tunnel", opts = roots(18), frames = 1 },
    {
        name = "roots_shaft",
        opts = roots(31),
        frames = 40,
        input = function(t)
            t.hold("right", 0, 39)
        end,
    },
    { name = "roots_gallery_a", opts = roots(50, 12), frames = 1 },
    { name = "roots_low_shade", opts = roots(56, 12), frames = 1 },
    { name = "roots_cavern", opts = roots(60, 23), frames = 1 },
    { name = "roots_pit_shade", opts = roots(78, 23), frames = 1 },
    { name = "roots_pods", opts = roots(84, 12), frames = 40 },
    { name = "roots_crawler_tunnel", opts = roots(108, 23), frames = 1 },
    { name = "roots_lantern", opts = { level = "roots", checkpoint = 1 }, frames = 1 },
    { name = "roots_ferry", opts = roots(140, 16), frames = 120 },
    { name = "roots_dash_pit", opts = roots(172, 16), frames = 1 },
    {
        name = "roots_corridor",
        opts = roots(193, 16),
        frames = 50,
        input = function(t)
            t.hold("down", 0, 49)
            t.hold("right", 10, 49)
        end,
    },
    { name = "roots_step", opts = roots(206, 16), frames = 1 },
    { name = "roots_lantern2", opts = { level = "roots", checkpoint = 2 }, frames = 1 },
    { name = "roots_gallery_b", opts = roots(246, 20), frames = 1 },
    { name = "roots_shade_pit", opts = roots(266, 31), frames = 1 },
    { name = "roots_bridge", opts = roots(284, 31), frames = 1 },
    { name = "roots_cache", opts = roots(318, 20), frames = 1 },
    { name = "roots_climb", opts = roots(350, 31), frames = 160 },
    { name = "roots_goal", opts = roots(380, 14), frames = 1 },
    { name = "grove_start", opts = { level = "grove" }, frames = 1 },
    { name = "grove_thorns", opts = grove(14), frames = 1 },
    { name = "grove_log", opts = grove(42), frames = 40 },
    { name = "grove_climb", opts = grove(57), frames = 1 },
    { name = "grove_climb_top", opts = grove(66, 37), frames = 1 },
    { name = "grove_lantern", opts = { level = "grove", checkpoint = 1 }, frames = 1 },
    { name = "grove_stack", opts = grove(73, 30), frames = 1 },
    { name = "grove_crown_a", opts = grove(84, 10), frames = 1 },
    { name = "grove_crown_pods", opts = grove(90, 10), frames = 40 },
    { name = "grove_twigs", opts = grove(100, 10), frames = 1 },
    { name = "grove_chasm", opts = grove(94, 30), frames = 1 },
    { name = "grove_ferry", opts = grove(110, 30), frames = 150 },
    { name = "grove_bough", opts = grove(142, 30), frames = 1 },
    { name = "grove_bridge", opts = grove(146, 30), frames = 1 },
    { name = "grove_dash", opts = grove(178, 30), frames = 1 },
    { name = "grove_lift", opts = grove(164, 30), frames = 200 },
    { name = "grove_crown_b", opts = grove(184, 10), frames = 1 },
    { name = "grove_cache", opts = grove(224, 10), frames = 1 },
    { name = "grove_lantern2", opts = { level = "grove", checkpoint = 2 }, frames = 1 },
    { name = "grove_descent", opts = grove(240, 30), frames = 1 },
    { name = "grove_leaf_down", opts = grove(250, 40), frames = 200 },
    { name = "grove_pit_shade", opts = grove(286, 50), frames = 1 },
    { name = "grove_arena_door", opts = { level = "grove", checkpoint = 3 }, frames = 1 },
    { name = "grove_arena", opts = grove(340, 50), frames = 1 },
    {
        name = "boss_door",
        opts = { level = "grove", checkpoint = 3 },
        frames = 75,
        input = function(t)
            t.hold("right", 0, 60)
        end,
    },
    { name = "boss_prowl", opts = bossFight(1), frames = 120, input = onLedge },
    { name = "boss_crouch", opts = bossFight(1), frames = 175, input = onLedge },
    { name = "boss_charge", opts = bossFight(1), frames = 218, input = onLedge },
    { name = "boss_daze", opts = bossFight(1), frames = 250, input = onLedge },
    { name = "boss_hit", opts = bossFight(1), frames = 266, input = stompFromLedge },
    { name = "boss_hit_burst", opts = bossFight(1), frames = 274, input = stompFromLedge },
    { name = "boss_dark", opts = bossFight(2), frames = 40, input = onLedge },
    { name = "boss_glint", opts = bossFight(2), frames = 100, input = onLedge },
    { name = "boss_glint_high", opts = bossFight(2), frames = 380, input = onLedge },
    { name = "boss_glint_dive", opts = bossFight(2), frames = 600, input = onLedge },
    { name = "boss_lunge", opts = bossFight(2), frames = 160, input = onLedge },
    { name = "boss_open", opts = bossFight(2), frames = 200, input = onLedge },
    { name = "boss_down", opts = lastHitOpts, frames = 207, input = lastHit },
    { name = "boss_dissolve", opts = lastHitOpts, frames = 280, input = lastHit },
    { name = "boss_won", opts = lastHitOpts, frames = 400, input = lastHit },
    { name = "climb_bottom", opts = { level = "climb" }, frames = 1 },
    { name = "climb_mid", opts = { level = "climb", at = 7 }, frames = 1 },
    { name = "climb_top", opts = { level = "climb", checkpoint = 1 }, frames = 1 },
    { name = "climb_peak", opts = { level = "climb", at = 30 }, frames = 1 },
    {
        name = "climb_fall",
        opts = { level = "climb", checkpoint = 1 },
        frames = 110,
        input = function(t)
            t.hold("right", 0, 109)
        end,
    },
    { name = "fox_start", opts = cp(0), frames = 1 },
    { name = "cp1_wide_pit", opts = cp(1), frames = 1 },
    { name = "cp2_crawler_thorns", opts = cp(2), frames = 1 },
    { name = "cp3_shade_tunnel", opts = cp(3), frames = 1 },
    { name = "cp4_low_shade", opts = cp(4), frames = 1 },
    {
        name = "fox_duck",
        opts = { level = "test", at = 98 },
        frames = 40,
        input = function(t)
            t.hold("down", 0, 39)
        end,
    },
    {
        name = "fox_crawl",
        opts = { level = "test", at = 92 },
        frames = 24,
        input = function(t)
            t.hold("down", 0, 23)
            t.hold("right", 6, 23)
        end,
    },
    {
        name = "fox_dash",
        opts = cp(1),
        frames = 92,
        input = function(t)
            t.hold("right", 0, 91)
            t.hold("jump", 66, 91)
            t.press("ability", 87)
        end,
    },
    {
        name = "fox_tunnel",
        opts = cp(3),
        frames = 40,
        input = function(t)
            t.hold("right", 0, 39)
        end,
    },
    { name = "cp5_leaf", opts = cp(5), frames = 150 },
    { name = "cp5_lift", opts = { level = "test", at = 133 }, frames = 200 },
    {
        name = "cp6_crumble",
        opts = cp(6),
        frames = 52,
        input = function(t)
            t.hold("right", 0, 51)
        end,
    },
    {
        name = "cp7_pod",
        opts = cp(7),
        frames = 50,
        input = function(t)
            t.hold("right", 0, 20)
        end,
    },
    { name = "cp8_shade_pit", opts = cp(8), frames = 1 },
    { name = "cp9_corridor", opts = cp(9), frames = 1 },
    {
        name = "won",
        opts = { level = "test", at = 266 },
        frames = 60,
        input = function(t)
            t.hold("right", 0, 59)
        end,
    },
    {
        name = "lost",
        opts = cp(1),
        frames = 400,
        input = function(t)
            t.hold("right", 0, 399)
        end,
    },
}

Game.bench = {
    sweep("edge_sweep", "edge"),
    sweep("roots_sweep", "roots"),
    sweep("grove_sweep", "grove"),
    -- Phase 2 in the dark: lunges, safe-spot motes, the open core; the fox
    -- stays invulnerable so the fight runs on.
    {
        name = "boss_dark",
        frames = 600,
        opts = { level = "grove", boss = 2 },
        drive = function(inst)
            inst.world.invuln = 1
        end,
    },
    sweep("test_sweep", "test"),
    sweep("climb_sweep", "climb"),
}

return Game
