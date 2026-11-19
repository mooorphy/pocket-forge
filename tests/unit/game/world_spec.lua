local World = require("src.game.world")
local config = require("src.game.config")
local InputState = require("src.core.input_state")

local DT = 1 / 60
local NAMES = { "left", "right", "jump", "ability" }

local function run(w, frames, held)
    local input = InputState.new(NAMES)
    for _ = 1, frames do
        input:update(held or {})
        w:step(input, DT)
    end
end

describe("world", function()
    it("starts at a checkpoint with the earlier ones reached", function()
        local w = World.new("test", "fox", { checkpoint = 2 })
        local s = w:snapshot()
        assert.are.equal(2, s.checkpoint)
        assert.are.equal(48 * 8, s.x)
        assert.are.equal(128 - config.creatures.fox.h, s.y)
        assert.is_true(w.level.checkpoints[1].active)
        assert.is_false(w.level.checkpoints[3].active)
    end)

    it("starts on the topmost floor of a column with `at`", function()
        local s = World.new("test", "fox", { at = 6 }):snapshot()
        assert.are.same({ 48, 96 - config.creatures.fox.h }, { s.x, s.y })
        assert.has_error(function()
            World.new("test", "fox", { at = 16 })
        end)
    end)

    it("starts on the first floor at or below a row with `at` and `row`", function()
        local s = World.new("test", "fox", { at = 6, row = 13 }):snapshot()
        assert.are.same({ 48, 128 - config.creatures.fox.h }, { s.x, s.y })
    end)

    it("counts motes once", function()
        local w = World.new("test", "fox", { checkpoint = 3 })
        run(w, 100, { right = true })
        assert.are.equal(3, w.motes)
        run(w, 10, { left = true })
        assert.are.equal(3, w.motes)
    end)

    it("blinks after a hit so a second hit right away does nothing", function()
        local w = World.new("test", "fox")
        w:hurt(0)
        w:hurt(0)
        assert.are.equal(config.hearts - 1, w.hearts)
        assert.is_true(w.invuln > 0)
    end)

    it("respawns at the last checkpoint after a fall and loses at 0 hearts", function()
        local w = World.new("test", "fox", { checkpoint = 1 })
        w.player.y = w.levelH + 1
        run(w, 1)
        assert.are.equal(config.hearts - 1, w.hearts)
        assert.are.equal(21 * 8, w:snapshot().x)
        w.hearts = 1
        w.player.y = w.levelH + 1
        run(w, 1)
        assert.are.equal("lost", w.status)
        assert.are.equal(0, w.hearts)
    end)

    it("reports events for sound", function()
        local w = World.new("test", "fox")
        local input = InputState.new(NAMES)
        input:update({ jump = true })
        w:step(input, DT)
        assert.are.equal(1, w.eventCount)
        assert.are.equal("jump", w.events[1].type)
    end)

    it("drops a thorn pod near the fox, shatters it on the floor and regrows it", function()
        local w = World.new("test", "fox", { checkpoint = 7 })
        local input = InputState.new(NAMES)
        local pod, seen = nil, {}
        for _, e in ipairs(w.level.entities) do
            pod = pod or (e.pod and e)
        end
        assert.are.equal(16 * 8, pod.floorY)
        w.player.x = pod.x - config.pod.trigger + 8
        for _ = 1, 200 do -- one cycle: wobble, drop, gone, grow
            input:update({})
            w:step(input, DT)
            for i = 1, w.eventCount do
                local t = w.events[i].type
                if t == "podDrop" or t == "shatter" or t == "regrow" then
                    seen[#seen + 1] = t
                end
            end
        end
        assert.are.equal("podDrop shatter regrow", table.concat(seen, " "))
        assert.are.equal(config.hearts, w.hearts)
        -- Back on its stem, and with the fox still near, about to wobble again.
        assert.are.equal(pod.homeY, pod.y)
        assert.is_true(pod.state == "hang" or pod.state == "wobble", pod.state)
    end)

    it("leaves a pod hanging while the fox is below the floor it falls on", function()
        local w = World.new("test", "fox", { checkpoint = 7 })
        local pod
        for _, e in ipairs(w.level.entities) do
            pod = pod or (e.pod and e)
        end
        pod.floorY = 13 * 8 -- as if a canopy branch lay between the pod and the fox
        w.player.x = pod.x
        run(w, 30)
        assert.are.equal("hang", pod.state)
    end)

    it("refuses unknown creatures and checkpoints", function()
        assert.has_error(function()
            World.new("test", "owl")
        end)
        assert.has_error(function()
            World.new("test", "fox", { checkpoint = 99 })
        end)
    end)
end)
