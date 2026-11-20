local Boss = require("src.game.boss")
local World = require("src.game.world")
local LB = require("src.game.platformer.level_builder")
local InputState = require("src.core.input_state")

local DT = 1 / 60
local CFG = {
    w = 20,
    h = 20,
    hover = 2,
    hitStop = 0.1,
    wake = 0.5,
    prowl = 30,
    prowlTime = 2,
    prowlStop = 36,
    crouch = 0.5,
    charge = 150,
    chargeUp = 20,
    daze = 1,
    flinch = 0.5,
    retreat = 1,
    retreatSpeed = 40,
    hits = 3,
    roar = 1,
    dark = 0.5,
    glint = 0.5,
    lunge = 200,
    open = 1,
    highLift = 26,
    diveFrom = 80,
    down = 1,
    downStop = 0.2,
    patterns = { { kind = "low", from = -1, safe = {} } },
}
local ARENA = { x0 = 0, x1 = 200, floorY = 100, spots = {} }

-- Steps the beast until its state changes or `limit` s pass; returns the
-- events seen.
local function stepWhile(b, target, from, limit)
    local events = {}
    local t = 0
    while b.state == from and t < limit do
        local e = Boss.update(b, CFG, target, DT)
        if e then
            events[#events + 1] = e
        end
        t = t + DT
    end
    return events
end

describe("boss", function()
    local fox = { x = 100, y = 93, w = 7, h = 7 }

    it("wakes, prowls to the target, crouches, charges and stands dazed at the wall", function()
        local b = Boss.new(ARENA, CFG)
        assert.are.equal("wake", b.state)
        stepWhile(b, fox, "wake", 2)
        assert.are.equal("prowl", b.state)
        stepWhile(b, fox, "prowl", 5)
        assert.are.equal("crouch", b.state)
        assert.is_true(b.x + b.w / 2 - (fox.x + fox.w / 2) <= CFG.prowlStop + 1)
        assert.are.equal(-1, b.dir)
        assert.are.same({ "bossCharge" }, stepWhile(b, fox, "crouch", 2))
        assert.are.same({ "bossWall" }, stepWhile(b, fox, "charge", 3))
        assert.are.equal("daze", b.state)
        assert.are.equal(ARENA.x0, b.x)
    end)

    it("floats above the floor and sits on it while dazed", function()
        local b = Boss.new(ARENA, CFG)
        assert.are.equal(ARENA.floorY - CFG.h - CFG.hover, b.y)
        b.x, b.state, b.dir = 50, "charge", -1
        stepWhile(b, fox, "charge", 3)
        assert.are.same({ "daze", ARENA.floorY - CFG.h }, { b.state, b.y })
    end)

    it("is open only while dazed and harmful while it moves", function()
        local b = Boss.new(ARENA, CFG)
        for state, open in pairs({ daze = true, prowl = false, charge = false, flinch = false }) do
            b.state = state
            assert.are.equal(open, Boss.open(b), state)
        end
        for state, harm in pairs({
            prowl = true,
            crouch = true,
            charge = true,
            retreat = false,
            daze = false,
            flinch = false,
            wake = false,
            roar = false,
        }) do
            b.state = state
            assert.are.equal(harm, Boss.harmful(b), state)
        end
    end)

    it("flinches after a hit, charges faster, and roars into phase 2 after three", function()
        local b = Boss.new(ARENA, CFG)
        b.state = "daze"
        Boss.hit(b, CFG)
        assert.are.same({ "flinch", 1 }, { b.state, b.hits })
        b.state, b.x = "charge", 100
        Boss.update(b, CFG, fox, DT)
        assert.is_true(math.abs((100 - b.x) - (CFG.charge + CFG.chargeUp) * DT) < 1e-9)
        Boss.hit(b, CFG)
        Boss.hit(b, CFG)
        assert.are.same({ "roar", 3, 1 }, { b.state, b.hits, b.phase })
        assert.are.same({ "bossPhase" }, stepWhile(b, fox, "roar", 2))
        assert.are.same({ "dark", 2, 0 }, { b.state, b.phase, b.hits })
    end)

    it("backs off after a daze, then prowls again", function()
        local b = Boss.new(ARENA, CFG)
        b.state, b.x = "daze", 0
        stepWhile(b, fox, "daze", 2)
        assert.are.equal("retreat", b.state)
        local x = b.x
        stepWhile(b, fox, "retreat", 2)
        assert.is_true(b.x > x)
        assert.are.equal("prowl", b.state)
    end)
end)

describe("phase 2", function()
    local config = require("src.game.config")
    local FOX = config.creatures.fox

    local function overlap(a, b)
        return a.x < b.x + b.w and a.x + a.w > b.x and a.y < b.y + b.h and a.y + a.h > b.y
    end

    local function foxAt(spot)
        return { x = spot.x - FOX.w / 2, y = spot.y - FOX.h, w = FOX.w, h = FOX.h }
    end

    it("misses every marked safe spot of each lunge and hits an unmarked one", function()
        local w = World.new("grove", "fox", { boss = 2 })
        local b, c = w.beast, config.boss
        local far = { x = -1000, y = 0, w = 1, h = 1 }
        for i, pattern in ipairs(c.patterns) do
            assert.are.equal(i, b.pattern)
            local safe, unsafe = {}, {}
            for group, spots in pairs(b.arena.spots) do
                local isSafe = false
                for _, g in ipairs(pattern.safe) do
                    isSafe = isSafe or g == group
                end
                for _, s in ipairs(spots) do
                    local list = isSafe and safe or unsafe
                    list[#list + 1] = foxAt(s)
                end
            end
            assert.are.equal(#safe, #b.safe)
            local hitUnsafe, frames = false, 0
            while b.state ~= "open" and frames < 600 do
                Boss.update(b, c, far, DT)
                frames = frames + 1
                if b.state == "lunge" then
                    for _, f in ipairs(safe) do
                        assert.is_false(
                            overlap(f, b),
                            pattern.kind .. " " .. i .. " hits a safe spot"
                        )
                    end
                    for _, f in ipairs(unsafe) do
                        hitUnsafe = hitUnsafe or overlap(f, b)
                    end
                end
            end
            assert.is_true(hitUnsafe, pattern.kind .. " " .. i .. " misses every spot")
            while b.state == "open" do
                Boss.update(b, c, far, DT)
            end
        end
    end)

    it("is open after a lunge, flinches on a hit, and goes down on the third", function()
        local w = World.new("grove", "fox", { boss = 2 })
        local b, c = w.beast, require("src.game.config").boss
        b.state = "open"
        assert.is_true(Boss.open(b))
        assert.are.equal("bossHit", Boss.hit(b, c))
        assert.are.equal("flinch", b.state)
        Boss.hit(b, c)
        assert.are.equal("bossDown", Boss.hit(b, c))
        assert.are.equal("down", b.state)
    end)
end)

describe("arena", function()
    it("shuts the door behind the fox, locks the camera and keeps the goal dark", function()
        local w = World.new("grove", "fox", { checkpoint = 3 })
        local a = w.level.arena
        local input = InputState.new({ "left", "right", "jump", "ability" })
        assert.are.equal(LB.AIR, LB.tileAt(w.level, a.door, a.top - 1))
        local frames = 0
        while not w.beast and frames < 300 do
            input:update({ right = true })
            w:step(input, DT)
            frames = frames + 1
        end
        assert.is_table(w.beast)
        for ty = a.top - a.doorRows, a.top - 1 do
            assert.are.equal(LB.GROUND, LB.tileAt(w.level, a.door, ty))
        end
        assert.is_table(w.camera.lock)
        local g = w.level.goal
        w.player.x, w.player.y = g.x, g.y + g.h - w.player.h
        input:update({})
        w:step(input, DT)
        assert.are.equal("running", w.status)
    end)

    it("keeps the motes taken and the time through a retry", function()
        local w = World.new("grove", "fox", { checkpoint = 3 })
        local n = 0
        for _, e in ipairs(w.level.entities) do
            if e.kind == "mote" then
                n = n + 1
                e.taken = n == 2 or n == 5
            end
        end
        w.time = 75.5
        local carry = w:carry()
        assert.are.same({ 2, 5 }, carry.taken)
        local again = World.new("grove", "fox", { checkpoint = 3, carry = carry })
        local s = again:snapshot()
        assert.are.same({ 2, 75.5, 3 }, { s.motes, s.time, s.checkpoint })
    end)

    it("starts inside with the fight on with `boss`", function()
        local s = World.new("grove", "fox", { boss = 1 }):snapshot()
        assert.is_true(s.arena)
        assert.are.same({ 1, 0, "wake" }, { s.phase, s.hits, s.boss.state })
        assert.has_error(function()
            World.new("edge", "fox", { boss = 1 })
        end)
    end)
end)
