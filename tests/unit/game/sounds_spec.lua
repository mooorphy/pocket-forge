local Synth = require("src.core.synth")
local Music = require("src.core.music")
local World = require("src.game.world")
local sounds = require("src.game.sounds")
local songs = require("src.game.songs")
local levels = require("src.game.levels")
local config = require("src.game.config")

local RATE = 8000

local function bounded(samples)
    for _, s in ipairs(samples) do
        if s < -1 or s > 1 or s ~= s then
            return false
        end
    end
    return true
end

local function source(path)
    local f = assert(io.open(path))
    local text = f:read("*a")
    f:close()
    return text
end

local function covered(name)
    return sounds.presets[name] ~= nil or sounds.silent[name] == true
end

describe("sounds", function()
    it("cover every world event", function()
        for _, name in ipairs(World.EVENTS) do
            assert.is_true(covered(name), "no sound for world event " .. name)
        end
    end)

    it("cover every sound the flow asks for", function()
        local n = 0
        for name in source("src/game/flow.lua"):gmatch('sound%("(%w+)"%)') do
            n = n + 1
            assert.is_true(covered(name), "no sound for flow sound " .. name)
        end
        assert.is_true(n >= 5)
        for _, name in ipairs(require("src.game.flow").LOGO_SOUNDS) do
            assert.is_true(covered(name), "no sound for logo chime " .. name)
        end
    end)

    it("list every event the world emits by name", function()
        local known = {}
        for _, name in ipairs(World.EVENTS) do
            known[name] = true
        end
        for _, file in ipairs({ "src/game/world.lua", "src/game/boss.lua" }) do
            local text = source(file)
            for name in text:gmatch(':emit%("(%w+)"') do
                assert.is_true(known[name], file .. " emits unlisted " .. name)
            end
            for name in text:gmatch('return "(boss%w+)"') do
                assert.is_true(known[name], file .. " returns unlisted " .. name)
            end
        end
    end)

    it("render bounded and short", function()
        for name, p in pairs(sounds.presets) do
            local samples = Synth.render(p, RATE)
            assert.is_true(bounded(samples), name)
            assert.is_true(#samples / RATE <= 2.5, name .. " is longer than 2.5 s")
        end
    end)
end)

describe("songs", function()
    local byName = {}
    for _, loop in ipairs(songs) do
        byName[loop.name] = loop
    end

    it("render every loop bounded with a sensible length", function()
        for _, loop in ipairs(songs) do
            local samples = loop.song and Music.render(loop.song, RATE)
                or Music.ambience(loop.ambience, RATE)
            assert.is_true(bounded(samples), loop.name)
            local s = #samples / RATE
            assert.is_true(s >= 8 and s <= 60, ("%s lasts %.1f s"):format(loop.name, s))
        end
    end)

    it("name every loop the flow and the levels play", function()
        for name in source("src/game/flow.lua"):gmatch('music%("(%w+)"') do
            assert.is_table(byName[name], "no loop " .. name)
        end
        assert.is_table(byName.boss)
        assert.is_table(byName[config.flow.ambience])
        for _, def in ipairs(levels.list) do
            local amb = def.look and def.look.ambience
            if amb then
                assert.is_table(byName[amb], def.id .. ": no ambience " .. amb)
            end
        end
    end)

    it("render the night bed first and the boss song last", function()
        assert.are.equal("night", songs[1].name)
        assert.are.equal("boss", songs[#songs].name)
    end)
end)
