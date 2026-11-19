local World = require("src.game.world")
local Anim = require("src.game.anim")
local config = require("src.game.config")

local DT = 1 / 60

-- A world with the creature standing at its start, and a fresh animation.
local function setup(creature)
    local w = World.new("test", creature or "fox")
    w.eventCount = 0
    w.frame = 50 -- outside the blink, on the first breathing pose
    return w, Anim.new()
end

local function event(w, kind)
    w.eventCount = 1
    w.events[1] = { type = kind, x = 0, y = 0 }
end

describe("anim", function()
    it("idles, breathes and blinks on the frame counter", function()
        local w, a = setup()
        local c = config.anim
        -- Frame numbers on the first breathing pose, the second, and a blink
        -- on the first: chosen for the tuning below.
        assert.are.same({ 24, 170, 7 }, { c.breath, c.blinkEvery, c.blinkLength })
        for _, case in ipairs({ { 192, 1 }, { 216, 2 }, { 340, 3 } }) do
            w.frame = case[1]
            a:update(w, DT)
            assert.are.same({ "idle", case[2] }, { a.anim, a.frame })
        end
    end)

    it("runs with the frame following the distance", function()
        local w, a = setup()
        w.player.vx = config.anim.runStride * 60
        a:update(w, DT)
        assert.are.same({ "run", 2 }, { a.anim, a.frame })
        a:update(w, DT)
        assert.are.same({ "run", 3 }, { a.anim, a.frame })
    end)

    it("shows jump, apex and fall in the air by vertical speed", function()
        local w, a = setup()
        w.player.onGround = false
        for _, case in ipairs({ { -200, "jump" }, { 0, "apex" }, { 200, "fall" } }) do
            w.player.vy = case[1]
            a:update(w, DT)
            assert.are.equal(case[2], a.anim)
        end
    end)

    it("squashes for a few frames after a landing", function()
        local w, a = setup()
        event(w, "land")
        a:update(w, DT)
        assert.are.equal("land", a.anim)
        w.eventCount = 0
        for _ = 1, config.anim.land do
            a:update(w, DT)
        end
        assert.are.equal("idle", a.anim)
    end)

    it("winces after a hit, over anything else", function()
        local w, a = setup()
        w.player.dashT = 0.1
        event(w, "hurt")
        a:update(w, DT)
        assert.are.equal("hurt", a.anim)
    end)

    it("dashes with afterimages", function()
        local w, a = setup()
        a:update(w, DT)
        assert.is_nil(a:ghost(config.anim.ghosts[1]))
        w.player.dashT = 0.1
        for _ = 1, config.anim.ghosts[#config.anim.ghosts] + 1 do
            a:update(w, DT)
        end
        assert.are.equal("dash", a.anim)
        assert.is_number(a:ghost(config.anim.ghosts[1]))
    end)

    it("squats, then stays low while ducking, and crawls when moving", function()
        local w, a = setup()
        w.player.crouching = true
        a:update(w, DT)
        assert.are.same({ "crouch", 1 }, { a.anim, a.frame })
        for _ = 1, config.anim.squat do
            a:update(w, DT)
        end
        assert.are.same({ "crouch", 2 }, { a.anim, a.frame })
        w.player.vx = 30
        a:update(w, DT)
        assert.are.equal("crawl", a.anim)
    end)

    it("crawls under a low ceiling without ducking", function()
        local w, a = setup()
        -- The test level's tunnel: free row 15 under the block at cols 74-81.
        w.player.x, w.player.y = 76 * 8, 16 * 8 - w.player.h
        a:update(w, DT)
        assert.are.same({ "crouch", 2 }, { a.anim, a.frame })
    end)
end)
