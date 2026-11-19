local LB = require("src.game.platformer.level_builder")
local Physics = require("src.game.platformer.physics")
local Reach = require("src.game.platformer.reach")
local LevelCheck = require("src.game.platformer.level_check")
local Camera = require("src.game.platformer.camera")

local DT = 1 / 60
local T = 8

local P = {
    run = 80,
    accelGround = 950,
    accelAir = 650,
    gravity = 650,
    jump = 232,
    maxFall = 230,
    jumpCut = 2.4,
    coyote = 0.09,
    buffer = 0.12,
    landSpeed = 140,
}

local function with(extra)
    local p = {}
    for k, v in pairs(P) do
        p[k] = v
    end
    for k, v in pairs(extra) do
        p[k] = v
    end
    return p
end

local DASH = with({ dash = { speed = 210, time = 0.17, cooldown = 0.35 } })
local CROUCH = with({
    dash = { speed = 210, time = 0.17, cooldown = 0.35 },
    crouch = { h = 4, speed = 30 },
})

local function build(W, H, fn)
    return LB.build({ id = "inline", W = W, H = H, build = fn }, {
        T = T,
        goal = { w = 12, h = 24 },
        checkpoint = { w = 6, h = 16 },
    })
end

local function steps(b, phys, L, n, ctl)
    for _ = 1, n do
        Physics.step(b, phys, ctl or { x = 0 }, L, DT)
    end
end

describe("level builder", function()
    local L = build(10, 6, function(b)
        b.ground(0, 9, 4)
        b.pit(4, 5)
        b.plat(6, 7, 2)
        b.hazard(8, 8, 3)
        b.start(1, 4)
        b.goal(8, 4)
        b.checkpoint(2, 4)
        b.entity("thing", 3, 4, 5, 6, { alive = true })
    end)

    it("paints ground, pits, platforms and hazards", function()
        assert.are.equal(LB.GROUND, LB.tileAt(L, 0, 5))
        assert.are.equal(LB.AIR, LB.tileAt(L, 4, 5))
        assert.are.equal(LB.PLATFORM, LB.tileAt(L, 6, 2))
        assert.is_true(LB.isHazard(LB.tileAt(L, 8, 3)))
    end)

    it("walls the sides and leaves the bottom open", function()
        assert.is_true(LB.isSolid(LB.tileAt(L, -1, 0)))
        assert.is_true(LB.isSolid(LB.tileAt(L, 10, 0)))
        assert.are.equal(LB.AIR, LB.tileAt(L, 2, 6))
    end)

    it("places start feet, boxes on their floor and entities", function()
        assert.are.same({ x = 8, y = 32 }, L.start)
        assert.are.equal(32, L.goal.y + L.goal.h)
        assert.are.equal(32, L.checkpoints[1].y + L.checkpoints[1].h)
        assert.are.same({ x = 16, y = 32 }, L.checkpoints[1].spawn)
        assert.is_true(L.entities[1].alive)
    end)
end)

describe("physics", function()
    local floorLevel = build(20, 10, function(b)
        b.ground(0, 19, 8)
        b.plat(5, 8, 5)
        b.block(12, 12, 6, 7)
    end)

    local function standing(x)
        local b = Physics.newBody(x, 64 - 7, 7, 7)
        b.onGround, b.wasGround = true, true
        return b
    end

    it("jumps about jump^2 / (2 gravity) high and lands again", function()
        local apex = Reach.apex(P)
        assert.is_true(math.abs(apex - P.jump ^ 2 / (2 * P.gravity)) < 3)
        local b = standing(16)
        steps(b, P, floorLevel, 1, { x = 0, jump = true, jumpHeld = true })
        assert.is_false(b.onGround)
        steps(b, P, floorLevel, 60, { x = 0, jumpHeld = true })
        assert.is_true(b.onGround)
        assert.are.equal(57, b.y)
    end)

    it("jumps lower when jump is released early", function()
        local b = standing(16)
        steps(b, P, floorLevel, 1, { x = 0, jump = true, jumpHeld = true })
        local top = b.y
        for _ = 1, 40 do
            Physics.step(b, P, { x = 0 }, floorLevel, DT)
            top = math.min(top, b.y)
        end
        assert.is_true(57 - top < Reach.apex(P) * 0.6)
    end)

    it("stops at walls and passes one-way platforms from below", function()
        local b = standing(80)
        steps(b, P, floorLevel, 60, { x = 1 })
        assert.are.equal(12 * T - 7, b.x)
        local up = standing(48)
        steps(up, P, floorLevel, 1, { x = 0, jump = true, jumpHeld = true })
        steps(up, P, floorLevel, 60, { x = 0, jumpHeld = true })
        assert.are.equal(5 * T - 7, up.y)
    end)

    it("still jumps shortly after leaving a ledge (coyote time)", function()
        local b = standing(0)
        b.y = 30
        b.onGround = true
        Physics.step(b, P, { x = 0 }, nil, DT)
        Physics.step(b, P, { x = 0, jump = true, jumpHeld = true }, nil, DT)
        assert.is_true(b.vy < 0)
    end)

    it("dashes about speed * time, once per air time", function()
        local b = Physics.newBody(0, 0, 7, 7)
        Physics.step(b, DASH, { x = 1, ability = true }, nil, DT)
        steps(b, DASH, nil, 10, { x = 1 })
        assert.is_true(math.abs(b.x - 210 * 0.17) < 5)
        b.dashCd = 0
        Physics.step(b, DASH, { x = 1, ability = true }, nil, DT)
        assert.is_true(b.dashT <= 0)
    end)

    it("ducks with the feet in place, crawls slowly, and neither jumps nor dashes", function()
        local b = standing(16)
        Physics.step(b, CROUCH, { x = 0, down = true }, floorLevel, DT)
        assert.is_true(b.crouching)
        assert.are.same({ 4, 60 }, { b.h, b.y })
        steps(b, CROUCH, floorLevel, 60, { x = 1, down = true, jump = true, ability = true })
        assert.are.same({ 4, 60, 30 }, { b.h, b.y, b.vx })
        assert.are.equal(0, b.dashT)
        Physics.step(b, CROUCH, { x = 0 }, floorLevel, DT)
        assert.is_false(b.crouching)
        assert.are.same({ 7, 57 }, { b.h, b.y })
    end)

    it("stays down under a ceiling too low to stand", function()
        local low = build(10, 10, function(b)
            b.ground(0, 9, 8)
            b.block(3, 5, 6, 6) -- ceiling with 8 px of room: too low for 12
        end)
        local b = Physics.newBody(20, 64 - 12, 7, 12)
        b.onGround, b.wasGround = true, true
        Physics.step(b, CROUCH, { x = 1, down = true }, low, DT)
        steps(b, CROUCH, low, 40, { x = 1, down = true })
        assert.is_true(b.x > 24 and b.x < 41, "under the ceiling at x " .. b.x)
        steps(b, CROUCH, low, 5, { x = 0 })
        assert.is_true(b.crouching)
        assert.is_false(Physics.fits(b, low, 12))
    end)
end)

describe("reach", function()
    it("gets farther with the ability and less far uphill", function()
        assert.is_true(Reach.gap(DASH, 0, true) > Reach.gap(DASH, 0, false) + 25)
        assert.is_true(Reach.gap(P, 24, false) < Reach.gap(P, 0, false))
        assert.is_true(Reach.gap(P, -24, false) > Reach.gap(P, 0, false))
    end)

    it("returns 0 above the jump height", function()
        assert.are.equal(0, Reach.gap(P, 60, false))
    end)
end)

describe("level check", function()
    local creatures = {
        { id = "small", w = 7, h = 7, phys = DASH },
        { id = "big", w = 9, h = 12, phys = P },
    }

    local function reasons(L)
        local list = {}
        for _, p in ipairs(LevelCheck.check(L, creatures)) do
            list[#list + 1] = p.reason
        end
        return table.concat(list, "\n")
    end

    it("passes a sound level", function()
        local L = build(30, 10, function(b)
            b.ground(0, 9, 8)
            b.ground(14, 29, 8)
            b.start(1, 8)
            b.checkpoint(16, 8)
            b.goal(26, 8)
        end)
        assert.are.equal("", reasons(L))
    end)

    it("lists every problem of a broken level", function()
        local L = build(60, 10, function(b)
            b.ground(0, 9, 8)
            b.ground(30, 59, 8) -- 20-tile gap: nobody makes it
            b.start(1, 8)
            b.start(2, 8)
            b.entity("crawler", 40, 50, 8, 6, { walker = true })
            b.entity("mote", 4, 60, 5, 5)
        end)
        local r = reasons(L)
        assert.matches("expected 1 start, found 2", r, 1, true)
        assert.matches("expected 1 goal, found 0", r, 1, true)
        assert.matches("expected at least one checkpoint", r, 1, true)
        assert.matches("mote inside a solid tile", r, 1, true)
        assert.matches("crawler has no floor below it", r, 1, true)
        assert.matches("gap of 20 tiles: small reaches", r, 1, true)
        assert.matches("big reaches", r, 1, true)
    end)

    it("proves an ability gate needs the ability", function()
        -- gateTop: the row the gate claims to land on (default the ledge's).
        local function gated(toTx, toTop, gateTop)
            return build(40, 12, function(b)
                b.ground(0, 39, 10)
                b.block(4, 6, 7, 9) -- stump, top row 7
                b.block(toTx, toTx + 3, toTop, toTop) -- ledge
                b.start(1, 10)
                b.checkpoint(30, 10)
                b.goal(34, 10)
                b.gate(6, 7, toTx, gateTop or toTop)
            end)
        end
        local dashOnly = { creatures[1] }
        -- 3 up and 10 across: only with the dash.
        assert.are.equal(0, #LevelCheck.check(gated(17, 4), dashOnly))
        -- 3 up and 5 across: a plain jump makes it.
        assert.matches(
            "without its ability",
            LevelCheck.check(gated(12, 4), dashOnly)[1].reason,
            1,
            true
        )
        -- 3 up and 15 across: not even with the dash.
        assert.matches(
            "with its ability",
            LevelCheck.check(gated(22, 4), dashOnly)[1].reason,
            1,
            true
        )
        -- An end in the air.
        assert.matches("floor", LevelCheck.check(gated(17, 4, 3), dashOnly)[1].reason, 1, true)
    end)

    it("names only the creatures that fall short of a gap", function()
        local L = build(40, 10, function(b)
            b.ground(0, 9, 8)
            b.ground(20, 39, 8) -- 10 tiles: the dash makes it, a plain jump not
            b.start(1, 8)
            b.checkpoint(24, 8)
            b.goal(34, 8)
        end)
        local r = reasons(L)
        assert.matches("big reaches", r, 1, true)
        assert.is_nil(r:find("small reaches", 1, true))
    end)
end)

describe("camera", function()
    local cfg = { lookahead = 20, aheadSpeed = 60 }

    it("snaps ahead of the focus and stays inside the level", function()
        local cam = Camera.new()
        Camera.snap(cam, 300, 1, 1000, 200, cfg)
        assert.are.equal(300 - 100 + 20, cam.x)
        Camera.snap(cam, 10, -1, 1000, 200, cfg)
        assert.are.equal(0, cam.x)
        Camera.snap(cam, 990, 1, 1000, 200, cfg)
        assert.are.equal(800, cam.x)
    end)

    it("keeps a whole-pixel distance to a moving focus", function()
        local cam = Camera.new()
        Camera.snap(cam, 300, 1, 1000, 200, cfg)
        for i = 1, 30 do
            local focus = math.floor(300 + i * 1.6)
            Camera.update(cam, focus, 1, 1000, 200, cfg, 1 / 60)
            assert.are.equal(focus - 100 + 20, cam.x)
        end
    end)

    it("shifts the look-ahead at a steady speed after a turn, and holds a lock", function()
        local cam = Camera.new()
        Camera.snap(cam, 500, 1, 1000, 200, cfg)
        local prev = cam.x
        for _ = 1, 40 do
            Camera.update(cam, 500, -1, 1000, 200, cfg, 1 / 60)
            assert.is_true(prev - cam.x <= 1)
            prev = cam.x
        end
        assert.are.equal(500 - 100 - 20, cam.x)
        cam.lock = 123
        Camera.snap(cam, 500, 1, 1000, 200, cfg)
        assert.are.equal(123, cam.x)
    end)
end)
