local LB = require("src.game.platformer.level_builder")
local Physics = require("src.game.platformer.physics")
local Reach = require("src.game.platformer.reach")
local LevelCheck = require("src.game.platformer.level_check")
local Platforms = require("src.game.platformer.platforms")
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

    describe("platform entities", function()
        local function level()
            local L = build(20, 12, function(b)
                b.ground(0, 19, 10)
            end)
            local plat = { x = 40, y = 48, w = 24, h = 4, dx = 0, dy = 0, solid = true }
            L.plats = { plat }
            return L, plat
        end
        local function move(L, plat, b, dx, dy, n, ctl)
            for _ = 1, n do
                plat.x, plat.y, plat.dx, plat.dy = plat.x + dx, plat.y + dy, dx, dy
                Physics.step(b, P, ctl or { x = 0 }, L, DT)
            end
        end

        it("lands on one from above and is carried along every axis", function()
            local L, plat = level()
            local b = Physics.newBody(44, 20, 7, 7)
            steps(b, P, L, 30)
            assert.are.same({ 41, true }, { b.y, b.onGround })
            assert.are.equal(plat, b.ride)
            move(L, plat, b, 1, 0, 10)
            assert.are.equal(54, b.x)
            move(L, plat, b, 0, -1, 10)
            assert.are.same({ 31, true }, { b.y, b.ride == plat })
            move(L, plat, b, 0, 1, 20)
            assert.are.same({ 51, true, true }, { b.y, b.onGround, b.ride == plat })
            assert.are.equal(54, b.x)
        end)

        it("is passed from below and dropped when it stops being solid", function()
            local L, plat = level()
            local b = Physics.newBody(44, 80 - 7, 7, 7)
            b.onGround, b.wasGround = true, true
            steps(b, P, L, 1, { x = 0, jump = true, jumpHeld = true })
            steps(b, P, L, 60, { x = 0, jumpHeld = true })
            assert.are.same({ 41, true }, { b.y, b.ride == plat })
            plat.solid = false
            steps(b, P, L, 60)
            assert.are.same({ 73, false }, { b.y, b.ride == plat })
        end)

        it("lets a rider walk off its end and jump off", function()
            local L, plat = level()
            local b = Physics.newBody(44, 41, 7, 7)
            b.onGround, b.wasGround = true, true
            steps(b, P, L, 1)
            assert.are.equal(plat, b.ride)
            move(L, plat, b, 0, 0, 40, { x = 1 })
            assert.is_nil(b.ride)
            steps(b, P, L, 40)
            assert.are.equal(73, b.y)
            local j = Physics.newBody(44, 41, 7, 7)
            j.onGround, j.wasGround = true, true
            steps(j, P, L, 1)
            steps(j, P, L, 1, { x = 0, jump = true, jumpHeld = true })
            assert.is_true(j.vy < 0 and j.ride == nil)
        end)
    end)
end)

describe("platforms", function()
    it("moves a mover along its path, resting at both ends", function()
        local e = { platform = "mover", x0 = 0, y0 = 8, x1 = 30, y1 = 8, speed = 30, pause = 0.5 }
        e.phase = 0
        local xs = {}
        for i, t in ipairs({ 0, 0.5, 1, 1.5, 2, 2.5, 3 }) do
            xs[i] = Platforms.pathAt(e, t)
        end
        assert.are.same({ 0, 0, 15, 30, 30, 15, 0 }, xs)
        Platforms.init(e)
        local x = e.x
        for f = 1, 90 do
            Platforms.update(e, f * DT, DT)
            x = x + e.dx
            assert.are.equal(e.x, x)
        end
        assert.are.same({ 30, 8 }, { e.x, e.y })
    end)

    it("shakes a crumbler after a landing, drops it and regrows it", function()
        local cfg = { shake = 0.4, regrow = 3, gravity = 500 }
        local e = { platform = "crumbler", x = 0, y = 40, w = 16, h = 4 }
        Platforms.init(e)
        local body = { x = 100, y = 0, w = 7, h = 7 }
        local function run(n)
            local seen = {}
            for _ = 1, n do
                local what = Platforms.update(e, 0, DT, body, cfg)
                if what then
                    seen[#seen + 1] = what
                end
            end
            return table.concat(seen, " ")
        end
        assert.are.equal("", run(30))
        body.ride = e
        assert.are.equal("crumble", run(1))
        body.ride = nil
        local n, what = 0, ""
        while what == "" and n < 60 do
            assert.is_true(e.solid)
            what, n = run(1), n + 1
        end
        assert.are.equal("break", what)
        assert.is_true(n >= 24 and n <= 25, "fell after " .. n .. " frames")
        assert.are.same({ false, "fall" }, { e.solid, e.state })
        run(30)
        assert.is_true(e.drop > 8)
        body.x, body.y = 4, 38
        assert.are.equal("", run(200))
        body.x = 100
        assert.are.equal("regrow", run(1))
        assert.are.same({ true, 0, "solid" }, { e.solid, e.drop, e.state })
    end)

    it("lists the tiles a platform stands on or passes", function()
        local cells = {}
        local lift = { platform = "mover", x0 = 8, y0 = 80, x1 = 8, y1 = 40, w = 16 }
        Platforms.cells(lift, T, function(tx, ty)
            cells[ty * 100 + tx] = true
        end)
        local n = 0
        for k in pairs(cells) do
            n = n + 1
            local tx, ty = k % 100, math.floor(k / 100)
            assert.is_true(tx >= 1 and tx <= 2 and ty >= 5 and ty <= 10)
        end
        assert.are.equal(12, n)
    end)
end)

describe("reach", function()
    -- Ground on row 10, a ledge `up` rows higher at cols 8-11, optionally
    -- a ceiling over the run-up.
    local function ledge(up, ceiling)
        return build(40, 12, function(b)
            b.ground(0, 39, 10)
            b.block(8, 11, 10 - up, 10 - up)
            if ceiling then
                b.block(0, 7, 6, 6)
            end
        end)
    end
    local jump = { dir = 1, jump = true, run = true }

    it("lands on a ledge within the jump height, not above it", function()
        assert.are.equal(48, Reach.fly(ledge(4), P, 7, 7, 40, 80, jump).y + 7)
        assert.are.equal(80, Reach.fly(ledge(6), P, 7, 7, 40, 80, jump).y + 7)
    end)

    it("bumps into ceilings", function()
        assert.are.equal(80, Reach.fly(ledge(4, true), P, 7, 7, 40, 80, jump).y + 7)
    end)

    it("crosses a gap with the dash that a plain jump falls into", function()
        local L = build(40, 12, function(b)
            b.ground(0, 9, 10)
            b.ground(20, 39, 10)
        end)
        assert.is_nil(Reach.fly(L, DASH, 7, 7, 73, 80, jump))
        local dashed = { dir = 1, jump = true, run = true, dash = "apex" }
        assert.is_true(Reach.fly(L, DASH, 7, 7, 73, 80, dashed).x >= 160)
    end)

    it("ends at a hazard when visit says so", function()
        local calls = 0
        local b = Reach.fly(ledge(4), P, 7, 7, 40, 80, jump, function()
            calls = calls + 1
            return calls < 5
        end)
        assert.is_nil(b)
        assert.are.equal(5, calls)
    end)
end)

describe("level check", function()
    local creatures = {
        { id = "small", w = 7, h = 7, phys = DASH },
        { id = "big", w = 9, h = 12, phys = P },
    }

    local function reasons(L, list)
        local out = {}
        for _, p in ipairs(LevelCheck.check(L, list or creatures)) do
            out[#out + 1] = p.reason
        end
        return table.concat(out, "\n")
    end

    local function mote(b, tx, ty)
        b.entity("mote", tx * T + 1, ty * T + 1, 5, 5, { collect = true })
    end

    it("passes a sound level", function()
        local L = build(30, 10, function(b)
            b.ground(0, 9, 8)
            b.ground(14, 29, 8)
            b.start(1, 8)
            b.checkpoint(16, 8)
            b.goal(26, 8)
            mote(b, 16, 5)
        end)
        assert.are.equal("", reasons(L))
    end)

    it("finds collectibles touched in the air, across tile columns", function()
        -- Motes over a 4-tile pit, each straddling two columns: one on the
        -- jump arc, one far above it.
        local function level(row)
            return build(30, 12, function(b)
                b.ground(0, 9, 10)
                b.ground(14, 29, 10)
                b.start(1, 10)
                b.checkpoint(16, 10)
                b.goal(26, 10)
                b.entity("mote", 11 * T + 5, row * T, 5, 5, { collect = true })
            end)
        end
        local small = { creatures[1] }
        assert.are.equal("", reasons(level(7), small))
        assert.matches("small: mote not reachable", reasons(level(1), small), 1, true)
    end)

    it("lists every structural problem", function()
        local L = build(60, 10, function(b)
            b.ground(0, 9, 8)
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
    end)

    it("names only the creatures that cannot reach the goal", function()
        local function gap(tiles)
            return build(50, 10, function(b)
                b.ground(0, 9, 8)
                b.ground(10 + tiles, 49, 8)
                b.start(1, 8)
                b.checkpoint(2, 8)
                b.goal(44, 8)
            end)
        end
        -- 10 tiles: the dash makes it, a plain jump not.
        local r = reasons(gap(10))
        assert.matches("big: goal not reachable from the start", r, 1, true)
        assert.matches("big: goal not reachable from checkpoint 1", r, 1, true)
        assert.is_nil(r:find("small:", 1, true))
        -- 20 tiles: nobody.
        assert.matches("small: goal not reachable from the start", reasons(gap(20)), 1, true)
    end)

    it("counts ceilings", function()
        -- A step 3 tiles up at col 15; with a ceiling 4 tiles above the
        -- floor over the run-up, the jump bumps its head.
        local function step(ceiling)
            return build(40, 12, function(b)
                b.ground(0, 39, 10)
                b.block(15, 39, 7, 9)
                if ceiling then
                    b.block(0, 14, 6, 6)
                end
                b.start(1, 10)
                b.checkpoint(30, 7)
                b.goal(34, 7)
            end)
        end
        local small = { creatures[1] }
        assert.are.equal("", reasons(step(false), small))
        assert.matches("goal not reachable from the start", reasons(step(true), small), 1, true)
    end)

    it("finds a collectible out of reach and a dead end", function()
        local L = build(40, 16, function(b)
            b.ground(0, 39, 8)
            b.block(10, 12, 8, 13, LB.AIR) -- a well 6 tiles deep
            b.start(1, 8)
            b.checkpoint(20, 8)
            b.goal(34, 8)
            mote(b, 25, 1)
        end)
        local r = reasons(L, { creatures[1] })
        assert.matches("small: mote not reachable", r, 1, true)
        assert.matches("small: dead end", r, 1, true)
    end)

    it("ends a move at hazards", function()
        -- Thorns 2 tiles wide and `tall` tiles high on the floor.
        local function thorns(tall)
            return build(40, 10, function(b)
                b.ground(0, 39, 8)
                b.block(10, 11, 8 - tall, 7, LB.HAZARD)
                b.start(1, 8)
                b.checkpoint(2, 8)
                b.goal(34, 8)
            end)
        end
        local big = { creatures[2] }
        assert.are.equal("", reasons(thorns(1), big))
        assert.matches("goal not reachable", reasons(thorns(5), big), 1, true)
    end)

    it("proves a cache needs the ability", function()
        -- From a stump (top row 7) to a ledge at toTx with motes above it.
        local function cache(toTx, empty)
            return build(40, 12, function(b)
                b.ground(0, 39, 10)
                b.block(4, 6, 7, 9)
                b.block(toTx, toTx + 3, 4, 4)
                if not empty then
                    for tx = toTx, toTx + 3 do
                        mote(b, tx, 3)
                    end
                end
                b.cache(toTx, 3, toTx + 3, 3)
                b.start(1, 10)
                b.checkpoint(30, 10)
                b.goal(34, 10)
            end)
        end
        local small = { creatures[1] }
        -- 3 up and 10 across: only with the dash.
        assert.are.equal("", reasons(cache(17), small))
        -- 3 up and 5 across: a plain jump makes it.
        assert.matches("cache reachable without the ability", reasons(cache(12), small), 1, true)
        -- 3 up and 15 across: not even with the dash.
        assert.matches("mote not reachable", reasons(cache(22), small), 1, true)
        assert.matches("cache holds no collectible", reasons(cache(17, true), small), 1, true)
    end)

    describe("with platform entities", function()
        local small = { creatures[1] }
        local function mover(b, x0, top0, x1, top1, w)
            b.entity("leaf", x0 * T, top0 * T, w * T, 4, {
                platform = "mover",
                x0 = x0 * T,
                y0 = top0 * T,
                x1 = x1 * T,
                y1 = top1 * T,
                speed = 30,
                pause = 0.5,
                phase = 0,
            })
        end

        it("crosses a gap along a moving platform's path", function()
            local function gap(leaf)
                return build(50, 10, function(b)
                    b.ground(0, 9, 8)
                    b.ground(30, 49, 8)
                    if leaf then
                        mover(b, 11, 8, 26, 8, 3)
                    end
                    b.start(1, 8)
                    b.checkpoint(2, 8)
                    b.goal(44, 8)
                end)
            end
            assert.are.equal("", reasons(gap(true), small))
            assert.matches("goal not reachable", reasons(gap(false), small), 1, true)
        end)

        it("rides a lift up to a ledge out of jump reach", function()
            local function lift(on)
                return build(40, 16, function(b)
                    b.ground(0, 39, 14)
                    b.block(20, 39, 6, 13)
                    if on then
                        mover(b, 17, 13, 17, 6, 3)
                    end
                    b.start(1, 14)
                    b.checkpoint(2, 14)
                    b.goal(34, 6)
                end)
            end
            assert.are.equal("", reasons(lift(true), small))
            assert.matches("goal not reachable", reasons(lift(false), small), 1, true)
        end)

        it("stands on a crumbler", function()
            local function crumble(on)
                return build(40, 10, function(b)
                    b.ground(0, 9, 8)
                    b.ground(20, 39, 8)
                    if on then
                        b.entity("crumble", 12 * T, 4 * T, 4 * T, 4, { platform = "crumbler" })
                    end
                    mote(b, 13, 1)
                    b.start(1, 8)
                    b.checkpoint(2, 8)
                    b.goal(34, 8)
                end)
            end
            assert.are.equal("", reasons(crumble(true), small))
            assert.matches("mote not reachable", reasons(crumble(false), small), 1, true)
        end)
    end)
end)

describe("camera", function()
    local cfg = {
        lookahead = 20,
        aheadSpeed = 60,
        rest = 100,
        deadTop = 50,
        deadBottom = 120,
        settleSpeed = 120,
        lookDown = { minFall = 150, delay = 0.1, max = 40, speed = 120 },
    }
    local bounds = { w = 1000, h = 600, viewW = 200, viewH = 160 }

    local function focus(x, y, opts)
        opts = opts or {}
        return {
            x = x,
            y = y,
            facing = opts.facing or 1,
            grounded = opts.grounded ~= false,
            vy = opts.vy or 0,
        }
    end

    local function snapped(y)
        local cam = Camera.new()
        Camera.snap(cam, focus(500, y), bounds, cfg)
        return cam
    end

    it("snaps ahead of the focus and stays inside the level", function()
        local cam = Camera.new()
        Camera.snap(cam, focus(300, 300), bounds, cfg)
        assert.are.equal(300 - 100 + 20, cam.x)
        Camera.snap(cam, focus(10, 300, { facing = -1 }), bounds, cfg)
        assert.are.equal(0, cam.x)
        Camera.snap(cam, focus(990, 300), bounds, cfg)
        assert.are.equal(800, cam.x)
    end)

    it("keeps a whole-pixel distance to a moving focus", function()
        local cam = Camera.new()
        Camera.snap(cam, focus(300, 300), bounds, cfg)
        for i = 1, 30 do
            local x = math.floor(300 + i * 1.6)
            Camera.update(cam, focus(x, 300), bounds, cfg, DT)
            assert.are.equal(x - 100 + 20, cam.x)
        end
    end)

    it("shifts the look-ahead at a steady speed after a turn, and holds a lock", function()
        local cam = snapped(300)
        local prev = cam.x
        for _ = 1, 40 do
            Camera.update(cam, focus(500, 300, { facing = -1 }), bounds, cfg, DT)
            assert.is_true(prev - cam.x <= 1)
            prev = cam.x
        end
        assert.are.equal(500 - 100 - 20, cam.x)
        cam.lock = { x = 123, y = 45 }
        Camera.snap(cam, focus(500, 300), bounds, cfg)
        Camera.update(cam, focus(500, 300), bounds, cfg, DT)
        assert.are.same({ 123, 45 }, { cam.x, cam.y })
    end)

    it("snaps the feet onto the rest row, inside the level", function()
        assert.are.equal(300 - 100, snapped(300).y)
        assert.are.equal(0, snapped(50).y)
        assert.are.equal(600 - 160, snapped(590).y)
    end)

    it("holds still through a hop inside the dead zone", function()
        local cam = snapped(300)
        local y, vy = 300, -232
        repeat
            vy = vy + 650 * DT
            y = math.min(300, y + vy * DT)
            Camera.update(
                cam,
                focus(500, math.floor(y), { grounded = false, vy = vy }),
                bounds,
                cfg,
                DT
            )
            assert.are.equal(200, cam.y)
        until y >= 300
        Camera.update(cam, focus(500, 300), bounds, cfg, DT)
        assert.are.equal(200, cam.y)
    end)

    it("follows at the dead zone's top edge while rising past it", function()
        local cam = snapped(300)
        Camera.update(cam, focus(500, 230, { grounded = false, vy = -200 }), bounds, cfg, DT)
        assert.are.equal(230 - cfg.deadTop, cam.y)
    end)

    it("settles at a steady speed after landing higher up", function()
        local cam = snapped(300)
        local prev = cam.y
        for _ = 1, 40 do
            Camera.update(cam, focus(500, 260), bounds, cfg, DT)
            assert.is_true(prev - cam.y <= 2)
            local screen = 260 - cam.y
            assert.is_true(screen >= cfg.deadTop and screen <= cfg.rest)
            prev = cam.y
        end
        assert.are.equal(260 - 100, cam.y)
    end)

    it("looks down during a long fall and back after landing", function()
        local cam = snapped(100)
        local y = 100
        for i = 1, 60 do
            y = y + 230 * DT
            local feet = math.floor(y)
            Camera.update(cam, focus(500, feet, { grounded = false, vy = 230 }), bounds, cfg, DT)
            local screen = feet - cam.y
            assert.is_true(screen <= cfg.deadBottom, "frame " .. i)
            assert.are.equal(math.floor(cam.y), cam.y)
        end
        assert.are.equal(cfg.deadBottom - cfg.lookDown.max, math.floor(y) - cam.y)
        local feet = math.floor(y)
        for _ = 1, 60 do
            Camera.update(cam, focus(500, feet), bounds, cfg, DT)
        end
        assert.are.equal(0, cam.down)
        assert.are.equal(feet - cfg.rest, cam.y)
    end)

    it("keeps y at 0 in a level one screen high", function()
        local flat = { w = 1000, h = 160, viewW = 200, viewH = 160 }
        local cam = Camera.new()
        Camera.snap(cam, focus(500, 128), flat, cfg)
        assert.are.equal(0, cam.y)
        for i = 1, 60 do
            local fall = { grounded = false, vy = 230 }
            Camera.update(cam, focus(500, 128 - 40 + i, fall), flat, cfg, DT)
            assert.are.equal(0, cam.y)
        end
    end)
end)
