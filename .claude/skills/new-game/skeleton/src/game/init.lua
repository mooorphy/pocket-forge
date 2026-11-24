-- Implements the game contract (docs/contract.md) on top of the pure world
-- in world.lua and the drawing in view.lua. The instance plays the sounds
-- the world asks for and starts the music.
--
-- Dev opts: scene=play starts past the title (`make run OPTS="scene=play"`).
local World = require("src.game.world")
local view = require("src.game.view")
local sounds = require("src.game.sounds")
local songs = require("src.game.songs")
local sfx = require("src.engine.audio.sfx")

local Game = {}

-- Append only: the order is the replay bitmask.
Game.actions = {
    { "left", "left" },
    { "right", "right" },
    { "up", "up" },
    { "down", "down" },
    { "confirm", "a" },
}

local Instance = {}
Instance.__index = Instance

function Game.new(_, opts)
    return setmetatable({ world = World.new(opts or {}), music = false }, Instance)
end

function Game.load()
    sfx.load(sounds.presets, songs)
end

function Instance:step(input)
    local w = self.world
    w:step(input)
    if w.sound then
        sfx.play(w.sound)
    end
    if not self.music then
        sfx.loop("theme", true)
        self.music = true
    end
end

function Instance:snapshot()
    local w = self.world
    return {
        frame = w.frame,
        status = "running",
        scene = w.scene,
        x = math.floor(w.x),
        y = math.floor(w.y),
    }
end

function Instance:draw()
    view.draw(self.world)
end

Game.scenes = {
    { name = "title", frames = 20 }, -- PRESS A is on for frames 0 to 29
    {
        name = "play",
        opts = { scene = "play" },
        frames = 40,
        input = function(t)
            t.hold("right", 0, 39)
            t.hold("down", 0, 19)
        end,
    },
}

Game.bench = {
    {
        name = "default",
        frames = 600,
        opts = { scene = "play" },
        drive = function(inst, frame)
            inst.world.x = frame % 200
        end,
    },
}

return Game
