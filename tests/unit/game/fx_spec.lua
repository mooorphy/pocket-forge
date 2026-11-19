local Fx = require("src.game.fx")
local config = require("src.game.config")

local DT = 1 / 60

-- A stand-in world that only carries events.
local function world(...)
    local w = { events = {}, eventCount = 0 }
    for i, kind in ipairs({ ... }) do
        w.events[i] = { type = kind, x = 100, y = 50 }
        w.eventCount = i
    end
    return w
end

local function live(fx, kind)
    local n = 0
    for _, p in ipairs(fx.pool) do
        if p.on and (not kind or p.kind == kind) then
            n = n + 1
        end
    end
    return n
end

describe("fx", function()
    it("bursts per event kind and ignores the rest", function()
        local fx = Fx.new()
        fx:update(world("mote", "defeat", "land", "jump"), DT)
        assert.are.equal(config.fx.spark.count, live(fx, "spark"))
        assert.are.equal(config.fx.puff.count, live(fx, "puff"))
        assert.are.equal(config.fx.dust.count, live(fx, "dust"))
    end)

    it("lets particles fade out and frees them", function()
        local fx = Fx.new()
        fx:update(world("mote"), DT)
        local p = fx.pool[1]
        assert.are.equal(1, Fx.frame(p))
        for _ = 1, math.ceil(config.fx.spark.life * 60) + 1 do
            fx:update(world(), DT)
        end
        assert.are.equal(0, live(fx))
    end)

    it("never grows past the pool and repeats with the same events", function()
        local a, b = Fx.new(), Fx.new()
        for _ = 1, 20 do
            a:update(world("defeat", "mote"), DT)
            b:update(world("defeat", "mote"), DT)
        end
        assert.are.equal(config.fx.max, #a.pool)
        assert.are.equal(a.pool[5].x, b.pool[5].x)
    end)
end)
