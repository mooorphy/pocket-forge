-- Lumen: implements the game contract (docs/contract.md) on top of the pure
-- world in world.lua and the drawing in view.lua. Phase B: starts straight
-- in a level; the title, select and the run arrive in phase E.
--
-- opts: level (default config.defaultLevel), creature ("fox" or "wyrm"),
-- checkpoint (start at that checkpoint, 1-based).
local engineConfig = require("src.config")
local config = require("src.game.config")
local World = require("src.game.world")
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
    return World.new(
        opts.level or config.defaultLevel,
        opts.creature or config.defaultCreature,
        { checkpoint = checkpoint }
    )
end

function Game.new(_, opts)
    opts = opts or {}
    return setmetatable({ opts = opts, world = newWorld(opts, opts.checkpoint) }, Instance)
end

function Game.load()
    sfx.load(sounds)
end

function Instance:step(input)
    local w = self.world
    if w.status ~= "running" then
        if input:pressed("confirm") or input:pressed("pause") then
            self.world = newWorld(self.opts)
        end
        return
    end
    w:step(input, DT)
    for i = 1, w.eventCount do
        sfx.play(w.events[i].type)
    end
end

function Instance:snapshot()
    return self.world:snapshot()
end

function Instance:draw()
    view.draw(self.world)
end

function Instance:recordOpts()
    local w = self.world
    return { level = w.levelId, creature = w.creatureId, checkpoint = w.checkpoint }
end

local function cp(k, creature)
    return { creature = creature or "fox", checkpoint = k }
end

Game.scenes = {
    { name = "fox_start", opts = cp(0), frames = 1 },
    { name = "wyrm_start", opts = cp(0, "wyrm"), frames = 1 },
    { name = "cp1_wide_pit", opts = cp(1), frames = 1 },
    { name = "cp2_crawler_thorns", opts = cp(2), frames = 1 },
    { name = "cp3_shade_tunnel", opts = cp(3), frames = 1 },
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
        name = "wyrm_glide",
        opts = cp(1, "wyrm"),
        frames = 140,
        input = function(t)
            t.hold("right", 0, 139)
            t.hold("jump", 93, 139)
            t.hold("ability", 93, 139)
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
    {
        name = "won",
        opts = cp(3),
        frames = 260,
        input = function(t)
            t.hold("right", 0, 259)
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

-- Sweeps the camera across the whole test level and back.
Game.bench = {
    {
        name = "test_sweep",
        frames = 600,
        opts = cp(0),
        drive = function(inst, frame)
            local w = inst.world
            local maxX = w.levelW - engineConfig.VW
            local x = (frame * 2) % (2 * maxX)
            w.camera.lock = x <= maxX and x or 2 * maxX - x
            w.camera.x = w.camera.lock
        end,
    },
}

return Game
