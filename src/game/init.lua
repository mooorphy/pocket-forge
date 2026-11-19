-- Stub game: implements the game contract (docs/contract.md) on top of the
-- pure world in world.lua and the drawing in view.lua. Replaced by the demo
-- game in Milestone 2.
local engineConfig = require("src.config")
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
    { "dash", "a" },
    { "restart", "start", "a" },
}

local Instance = {}
Instance.__index = Instance

local DT = 1 / engineConfig.FPS

function Game.new(seed, opts)
    return setmetatable({
        seed = seed,
        opts = opts or {},
        round = 0,
        world = World.new(seed, opts),
    }, Instance)
end

function Game.load()
    view.load()
    sfx.load(sounds)
end

function Instance:step(input)
    local w = self.world
    if w.status ~= "running" then
        if input:pressed("restart") then
            self.round = self.round + 1
            self.world = World.new(self.seed + self.round, self.opts)
        end
        return
    end
    w:step(input, DT)
    for _, name in ipairs(w.events) do
        sfx.play(name)
    end
end

function Instance:snapshot()
    return self.world:snapshot()
end

function Instance:draw()
    view.draw(self.world)
end

-- Fixed layout on the bottom row: three motes in a line right of the start.
local LINE = {
    start = { x = 30, y = 120 },
    motes = { { 60, 121 }, { 110, 121 }, { 160, 121 } },
}

Game.scenes = {
    { name = "start", frames = 1 },
    {
        name = "midway",
        frames = 70,
        input = function(t)
            t.hold("right", 0, 69)
            t.hold("down", 20, 50)
            t.press("dash", 60)
        end,
    },
    {
        name = "won",
        opts = LINE,
        frames = 200,
        input = function(t)
            t.hold("right", 0, 199)
        end,
    },
    { name = "lost", frames = 20 * engineConfig.FPS + 5 },
}

-- Circles the sprite around the field centre; the clock is held so the run
-- never ends.
Game.bench = {
    {
        name = "default",
        frames = 600,
        drive = function(inst, frame)
            local w = inst.world
            local a = frame / 40
            w.x = math.floor(52 + math.cos(a) * 40)
            w.y = math.floor(85 + math.sin(a) * 40)
            w.time = 0
        end,
    },
}

return Game
