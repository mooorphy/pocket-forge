-- Lumen's rules (pure, no love): one creature in one level. Motes, lantern
-- checkpoints, the great lantern as goal, thorns, pits, crawlers,
-- flutter-shades, glowing leaves and crumbling branches (platform
-- entities, platformer/platforms.lua), falling thorn pods, hearts with
-- invulnerability after a hit.
--
-- Each step fills self.events[1..self.eventCount] with { type, x, y } for
-- sound and effects; the tables are reused between steps. Types: jump,
-- dash, land, mote, checkpoint, stomp, defeat (dash hit), hurt, fall,
-- respawn, goal, lost, crumble (a branch starts shaking), break (it
-- falls), regrow (a branch or pod is back), podDrop, shatter (a pod hit
-- the floor or the creature), doorShut (the arena closes, the fight
-- starts), bossCharge, bossWall (a charge or lunge ends), bossHit,
-- bossPhase, bossLunge, bossDown (the last hit), then goal once it is gone.
--
-- A level with an arena (b.arena) ends with the shadow beast: the door
-- shuts once the creature is fully inside, the camera locks on the arena,
-- and the great lantern does nothing until the beast is down.
local engineConfig = require("src.config")
local config = require("src.game.config")
local levels = require("src.game.levels")
local LB = require("src.game.platformer.level_builder")
local Physics = require("src.game.platformer.physics")
local Platforms = require("src.game.platformer.platforms")
local Camera = require("src.game.platformer.camera")
local Boss = require("src.game.boss")

local floor, abs, min = math.floor, math.abs, math.min

local World = {}
World.__index = World

-- Every event type a step can report (sounds must cover each one).
World.EVENTS = {
    "jump",
    "dash",
    "land",
    "mote",
    "checkpoint",
    "stomp",
    "defeat",
    "hurt",
    "fall",
    "respawn",
    "goal",
    "lost",
    "crumble",
    "break",
    "regrow",
    "podDrop",
    "shatter",
    "doorShut",
    "bossCharge",
    "bossWall",
    "bossHit",
    "bossPhase",
    "bossLunge",
    "bossDown",
    "bossGone",
}

local function overlap(a, b)
    return a.x < b.x + b.w and a.x + a.w > b.x and a.y < b.y + b.h and a.y + a.h > b.y
end

-- opts.checkpoint: start at that checkpoint (1-based); earlier ones count
-- as reached. opts.at: start on the topmost floor of that tile column, or
-- with opts.row on the first floor at or below that row (development:
-- scenes and `make run`); it does not move the respawn point. opts.boss
-- (1 or 2): start inside the arena with the fight on in that phase, with
-- opts.hits hits of it already landed (development). opts.carry: { taken, time } from World:carry, kept by a
-- retry from the arena entrance.
function World.new(levelId, creatureId, opts)
    local creature = config.creatures[creatureId]
        or error(("unknown creature %q"):format(tostring(creatureId)))
    local L = levels.build(levelId)
    local self = setmetatable({
        level = L,
        levelId = levelId,
        creatureId = creatureId,
        creature = creature,
        frame = 0,
        time = 0,
        status = "running",
        hearts = config.hearts,
        invuln = 0,
        freeze = 0, -- s left of a hit stop
        motes = 0,
        moteTotal = 0,
        defeated = 0,
        checkpoint = 0,
        spawn = { x = L.start.x, y = L.start.y },
        levelW = L.W * L.T,
        levelH = L.H * L.T,
        camera = Camera.new(),
        camFocus = { x = 0, y = 0, facing = 1, grounded = true, vy = 0 },
        camBounds = {
            w = L.W * L.T,
            h = L.H * L.T,
            viewW = engineConfig.VW,
            viewH = engineConfig.VH,
        },
        events = {},
        eventCount = 0,
        thornBox = { x = 0, y = 0, w = config.thorn.w, h = config.thorn.h },
    }, World)
    L.plats = {}
    for _, e in ipairs(L.entities) do
        if e.kind == "mote" then
            self.moteTotal = self.moteTotal + 1
        elseif e.platform then
            Platforms.init(e)
            L.plats[#L.plats + 1] = e
        elseif e.pod then
            e.state, e.t, e.vy, e.floorY = "hang", 0, 0, nil
            local tx = floor((e.x + e.w / 2) / L.T)
            for ty = floor(e.homeY / L.T) + 1, L.H - 1 do
                if LB.isFloor(LB.tileAt(L, tx, ty)) then
                    e.floorY = ty * L.T
                    break
                end
            end
        end
    end
    local carry = opts and opts.carry
    if carry then
        local taken, n = {}, 0
        for _, i in ipairs(carry.taken) do
            taken[i] = true
        end
        for _, e in ipairs(L.entities) do
            if e.kind == "mote" then
                n = n + 1
                e.taken = taken[n] or false
            end
        end
        self.motes, self.time = #carry.taken, carry.time
    end
    local k = opts and opts.checkpoint or 0
    if k > 0 then
        local cp = L.checkpoints[k] or error(("level %s has no checkpoint %d"):format(levelId, k))
        for i = 1, k do
            L.checkpoints[i].active = true
        end
        self.checkpoint, self.spawn = k, { x = cp.spawn.x, y = cp.spawn.y }
    end
    self.onPhysics = function(name)
        local p = self.player
        self:emit(name, p.x + p.w / 2, p.y + p.h)
    end
    self:placePlayer()
    local at = opts and opts.at
    if at then
        local ty = opts.row or 0
        while ty < L.H and not LB.isFloor(LB.tileAt(L, at, ty)) do
            ty = ty + 1
        end
        if ty >= L.H then
            error(("level %s has no floor in column %d"):format(levelId, at))
        end
        self.player.x, self.player.y = at * L.T, ty * L.T - creature.h
        self:snapCamera()
    end
    if opts and opts.boss then
        local a = L.arena or error(("level %s has no arena"):format(levelId))
        self.player.x, self.player.y = a.x0 * L.T, a.top * L.T - creature.h
        self:startFight(opts.boss)
        self.beast.hits = opts.hits or 0
    end
    return self
end

-- What a retry from the arena entrance keeps: the motes taken (their
-- order among the level's motes) and the time.
function World:carry()
    local taken, n = {}, 0
    for _, e in ipairs(self.level.entities) do
        if e.kind == "mote" then
            n = n + 1
            if e.taken then
                taken[#taken + 1] = n
            end
        end
    end
    return { taken = taken, time = self.time }
end

-- Shuts the arena door, locks the camera on the arena and wakes the beast.
function World:startFight(phase)
    local L, a = self.level, self.level.arena
    local T = L.T
    for ty = a.top - a.doorRows, a.top - 1 do
        L.grid[ty + 1][a.door + 1] = LB.GROUND
    end
    local w = (a.x1 - a.x0 + 1) * T
    self.camera.lock = {
        x = a.x0 * T - floor((engineConfig.VW - w) / 2),
        y = (a.top + 1) * T - engineConfig.VH,
    }
    self.doorFrame = self.frame
    local spots = {}
    for group, list in pairs(a.spots or {}) do
        spots[group] = {}
        for i, s in ipairs(list) do
            spots[group][i] = { x = (s[1] + 0.5) * T, y = s[2] * T }
        end
    end
    self.beast = Boss.new(
        { x0 = a.x0 * T, x1 = (a.x1 + 1) * T, floorY = a.top * T, spots = spots },
        config.boss,
        phase
    )
    if phase == 2 then
        self.phaseFrame = self.frame
    end
    self:snapCamera()
    self:emit("doorShut", a.door * T + T / 2, a.top * T)
end

-- The arena: shut the door behind the creature, step the beast, and its
-- touch: a stomp or a dash on the open beast is a hit, touching it while
-- it prowls, crouches or charges hurts.
function World:updateArena(dt)
    local a, p = self.level.arena, self.player
    if not self.beast then
        if p.x >= (a.x0 + 1) * self.level.T then
            self:startFight(1)
        end
        return
    end
    local b, c = self.beast, config.boss
    local event = Boss.update(b, c, p, dt)
    if event then
        self:emit(event, b.x + b.w / 2, b.y + b.h)
        if event == "bossWall" then
            self.wallFrame = self.frame
        elseif event == "bossPhase" then
            self.phaseFrame = self.frame
        elseif event == "bossGone" then
            -- The light is back: the great lantern lights itself.
            self.beastDown, self.status = true, "won"
            self:emit("goal", self.level.goal.x + self.level.goal.w / 2, self.level.goal.y)
            return
        end
    end
    if not overlap(p, b) then
        return
    end
    local stomp = p.vy > 0 and p.y + p.h - b.y < config.stomp.window
    if Boss.open(b) and (stomp or p.dashT > 0) then
        local hit = Boss.hit(b, c)
        self:emit(hit, b.x + b.w / 2, b.y + b.h / 2)
        -- The world holds still for a moment: the hit lands.
        self.hitFrame, self.freeze = self.frame, c.hitStop
        if hit == "bossDown" then
            self.downFrame, self.freeze = self.frame, c.downStop
        end
        if stomp then
            p.vy, p.canDash = -config.stomp.bounce, true
        end
    elseif Boss.harmful(b) then
        self:hurt(b.x + b.w / 2)
    end
end

function World:emit(kind, x, y)
    local n = self.eventCount + 1
    local e = self.events[n]
    if not e then
        e = {}
        self.events[n] = e
    end
    e.type, e.x, e.y = kind, x, y
    self.eventCount = n
end

-- A fresh body at the spawn point, feet on its floor.
function World:placePlayer()
    local c = self.creature
    self.player = Physics.newBody(self.spawn.x, self.spawn.y - c.h, c.w, c.h)
    self.player.onGround, self.player.wasGround = true, true
    self:snapCamera()
end

-- The camera follows the creature's centre and feet as drawn (whole
-- pixels), so the creature holds still on screen while running.
function World:cameraFocus()
    local p, f = self.player, self.camFocus
    f.x, f.y = floor(p.x) + floor(p.w / 2), floor(p.y) + p.h
    f.facing, f.grounded, f.vy = p.facing, p.onGround, p.vy
    return f
end

function World:snapCamera()
    Camera.snap(self.camera, self:cameraFocus(), self.camBounds, config.camera)
end

function World:lose()
    self.status, self.hearts = "lost", 0
    self:emit("lost", self.player.x, self.player.y)
end

-- A hit from something at fromX: a heart, knockback, a short blink.
function World:hurt(fromX)
    local p, c = self.player, config.hurt
    if self.invuln > 0 then
        return
    end
    self.hearts = self.hearts - 1
    self.invuln = c.invuln
    p.dashT = 0
    p.vx = (p.x + p.w / 2 < fromX and -1 or 1) * c.knockbackX
    p.vy = -c.knockbackY
    self:emit("hurt", p.x + p.w / 2, p.y + p.h / 2)
    if self.hearts <= 0 then
        self:lose()
    end
end

-- Fell out of the level: a heart and back to the last checkpoint.
function World:fall()
    self.hearts = self.hearts - 1
    self:emit("fall", self.player.x, self.levelH)
    if self.hearts <= 0 then
        self:lose()
        return
    end
    self:placePlayer()
    self.invuln = config.hurt.respawnInvuln
    self:emit("respawn", self.spawn.x, self.spawn.y)
end

function World:updateThorns()
    local p, L, T, box = self.player, self.level, self.level.T, self.thornBox
    for ty = floor(p.y / T), floor((p.y + p.h) / T) do
        for tx = floor(p.x / T), floor((p.x + p.w) / T) do
            if LB.isHazard(LB.tileAt(L, tx, ty)) then
                box.x, box.y = tx * T + config.thorn.x, ty * T + config.thorn.y
                if overlap(p, box) then
                    self:hurt(tx * T + T / 2)
                    return
                end
            end
        end
    end
end

-- Walks, turning at walls, hazards and the end of its floor.
function World:patrol(e, dt)
    local L, T = self.level, self.level.T
    e.x = e.x + e.vx * dt
    local front = floor((e.vx > 0 and e.x + e.w or e.x - 0.01) / T)
    local body = LB.tileAt(L, front, e.top - 1)
    if LB.isSolid(body) or LB.isHazard(body) or not LB.isFloor(LB.tileAt(L, front, e.top)) then
        e.x = e.x - e.vx * dt
        e.vx = -e.vx
    end
end

-- Flies back and forth around its home, bobbing.
function World:fly(e, dt)
    local c = config.shade
    e.x = e.x + e.vx * dt
    if (e.vx < 0 and e.x < e.homeX - c.range) or (e.vx > 0 and e.x > e.homeX + c.range) then
        e.vx = -e.vx
    end
    e.y = e.homeY + floor(math.sin(self.time * c.bobSpeed + e.phase) * c.bob + 0.5)
end

-- Touching an enemy: a stomp from above or a dash defeats it, anything else
-- hurts.
function World:contact(e)
    local p = self.player
    if not overlap(p, e) then
        return
    end
    local stomp = p.vy > 0 and p.y + p.h - e.y < config.stomp.window
    if stomp or p.dashT > 0 then
        e.alive = false
        self.defeated = self.defeated + 1
        self:emit(stomp and "stomp" or "defeat", e.x + e.w / 2, e.y + e.h / 2)
        if stomp then
            p.vy, p.canDash = -config.stomp.bounce, true
        end
    else
        self:hurt(e.x + e.w / 2)
    end
end

local POD_HURTS = { hang = true, wobble = true, drop = true }

function World:shatter(e)
    e.state, e.t, e.vy = "gone", 0, 0
    self:emit("shatter", e.x + e.w / 2, e.y + e.h)
end

-- A thorn pod: wobbles when the creature comes near below it, above the
-- floor it falls on (a pod on a canopy ignores the path far below), drops,
-- shatters on the floor or the creature, grows back.
function World:updatePod(e, dt)
    local c, p = config.pod, self.player
    e.t = e.t + dt
    if e.state == "hang" then
        local below = p.y > e.y and (not e.floorY or p.y + p.h <= e.floorY)
        if below and abs(p.x + p.w / 2 - (e.x + e.w / 2)) < c.trigger then
            e.state, e.t = "wobble", 0
        end
    elseif e.state == "wobble" then
        if e.t >= c.wobble then
            e.state, e.t, e.vy = "drop", 0, 0
            self:emit("podDrop", e.x + e.w / 2, e.y)
        end
    elseif e.state == "drop" then
        e.vy = min(c.maxFall, e.vy + c.gravity * dt)
        e.y = e.y + e.vy * dt
        if e.floorY and e.y + e.h >= e.floorY then
            e.y = e.floorY - e.h
            self:shatter(e)
        elseif e.y > self.levelH then
            e.state, e.t = "gone", 0
        end
    elseif e.state == "gone" then
        if e.t >= c.regrow then
            e.state, e.t, e.y = "grow", 0, e.homeY
            self:emit("regrow", e.x + e.w / 2, e.y)
        end
    elseif e.t >= c.grow then
        e.state, e.t = "hang", 0
    end
    if POD_HURTS[e.state] and overlap(p, e) then
        self:hurt(e.x + e.w / 2)
        if e.state == "drop" then
            self:shatter(e)
        end
    end
end

function World:updatePlatforms(dt)
    local t = self.frame / engineConfig.FPS
    for _, e in ipairs(self.level.plats) do
        local what = Platforms.update(e, t, dt, self.player, config.crumble)
        if what then
            self:emit(what, e.x + e.w / 2, e.y)
        end
    end
end

function World:updateEntities(dt)
    local p = self.player
    for _, e in ipairs(self.level.entities) do
        if e.pod then
            self:updatePod(e, dt)
        elseif e.enemy and e.alive then
            if e.kind == "crawler" then
                self:patrol(e, dt)
            else
                self:fly(e, dt)
            end
            self:contact(e)
        elseif e.kind == "mote" and not e.taken and overlap(p, e) then
            e.taken = true
            self.motes = self.motes + 1
            self:emit("mote", e.x + e.w / 2, e.y + e.h / 2)
        end
        if self.status ~= "running" then
            return
        end
    end
end

function World:updateLanterns()
    local p, L = self.player, self.level
    for i, cp in ipairs(L.checkpoints) do
        if not cp.active and overlap(p, cp) then
            cp.active = true
            self.checkpoint, self.spawn = i, { x = cp.spawn.x, y = cp.spawn.y }
            self:emit("checkpoint", cp.x + cp.w / 2, cp.y)
        end
    end
    -- An arena's goal waits until the beast is down.
    if overlap(p, L.goal) and not (L.arena and not self.beastDown) then
        self.status = "won"
        self:emit("goal", L.goal.x + L.goal.w / 2, L.goal.y)
    end
end

-- The title's backdrop: the clock, the moving platforms and the enemy
-- patrols run; the creature is left out (nothing touches it, no events).
function World:demoStep(dt)
    self.eventCount = 0
    self.frame = self.frame + 1
    self.time = self.time + dt
    local t = self.frame / engineConfig.FPS
    for _, e in ipairs(self.level.plats) do
        if e.platform == "mover" then
            Platforms.update(e, t, dt, self.player, config.crumble)
        end
    end
    for _, e in ipairs(self.level.entities) do
        if e.enemy and e.alive then
            if e.kind == "crawler" then
                self:patrol(e, dt)
            else
                self:fly(e, dt)
            end
        end
    end
end

-- input: the game's InputState. After the level ended only the frame
-- counter runs on (blinks, flicker and particles in the end screens).
function World:step(input, dt)
    self.eventCount = 0
    if self.status ~= "running" then
        self.frame = self.frame + 1
        return
    end
    self.frame = self.frame + 1
    if self.freeze > 0 then
        self.freeze = self.freeze - dt
        return
    end
    self.time = self.time + dt
    self.invuln = math.max(0, self.invuln - dt)

    local ctl = self.ctl or {}
    self.ctl = ctl
    ctl.x = (input:down("right") and 1 or 0) - (input:down("left") and 1 or 0)
    ctl.jump, ctl.jumpHeld = input:pressed("jump"), input:down("jump")
    ctl.ability, ctl.down = input:pressed("ability"), input:down("down")
    self:updatePlatforms(dt)
    Physics.step(self.player, self.creature.phys, ctl, self.level, dt, self.onPhysics)

    local p = self.player
    if p.y > self.levelH then
        self:fall()
        return
    end
    self:updateThorns()
    if self.status == "running" then
        self:updateEntities(dt)
    end
    if self.status == "running" and self.level.arena then
        self:updateArena(dt)
    end
    if self.status == "running" then
        self:updateLanterns()
    end
    Camera.update(self.camera, self:cameraFocus(), self.camBounds, config.camera, dt)
end

function World:snapshot()
    local p = self.player
    local enemies, plats, pods = {}, {}, {}
    for _, e in ipairs(self.level.entities) do
        if e.enemy and e.alive then
            enemies[#enemies + 1] =
                { kind = e.kind, x = floor(e.x), y = floor(e.y), w = e.w, h = e.h }
        elseif e.platform then
            plats[#plats + 1] =
                { kind = e.kind, x = e.x, y = e.y, w = e.w, state = e.state, solid = e.solid }
        elseif e.pod then
            pods[#pods + 1] = { x = e.x, y = floor(e.y), w = e.w, h = e.h, state = e.state }
        end
    end
    local b, boss = self.beast, nil
    if b then
        boss = {
            state = b.state,
            x = floor(b.x),
            y = floor(b.y),
            w = b.w,
            h = b.h,
            dir = b.dir,
            open = Boss.open(b),
        }
    end
    local safe
    if b and b.safe then
        safe = {}
        for i, s in ipairs(b.safe) do
            safe[i] = { x = s.x, y = s.y }
        end
    end
    return {
        arena = b ~= nil,
        phase = b and b.phase,
        hits = b and b.hits,
        boss = boss,
        safe = safe,
        frame = self.frame,
        status = self.status,
        level = self.levelId,
        creature = self.creatureId,
        x = floor(p.x),
        y = floor(p.y),
        h = p.h,
        crouch = p.crouching,
        hearts = self.hearts,
        motes = self.motes,
        moteTotal = self.moteTotal,
        time = self.time,
        checkpoint = self.checkpoint,
        defeated = self.defeated,
        camX = self.camera.x,
        camY = self.camera.y,
        enemies = enemies,
        plats = plats,
        pods = pods,
    }
end

return World
