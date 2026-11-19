-- Lumen's rules (pure, no love): one creature in one level. Motes, lantern
-- checkpoints, the great lantern as goal, thorns, pits, crawlers and
-- flutter-shades, hearts with invulnerability after a hit.
--
-- Each step fills self.events[1..self.eventCount] with { type, x, y } for
-- sound and effects; the tables are reused between steps. Types: jump,
-- dash, land, mote, checkpoint, stomp, defeat (dash hit), hurt, fall,
-- respawn, goal, lost.
local engineConfig = require("src.config")
local config = require("src.game.config")
local levels = require("src.game.levels")
local LB = require("src.game.platformer.level_builder")
local Physics = require("src.game.platformer.physics")
local Camera = require("src.game.platformer.camera")

local floor = math.floor

local World = {}
World.__index = World

local function overlap(a, b)
    return a.x < b.x + b.w and a.x + a.w > b.x and a.y < b.y + b.h and a.y + a.h > b.y
end

-- opts.checkpoint: start at that checkpoint (1-based); earlier ones count
-- as reached. opts.at: start on the topmost floor of that tile column
-- (development: scenes and `make run`); it does not move the respawn point.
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
    for _, e in ipairs(L.entities) do
        if e.kind == "mote" then
            self.moteTotal = self.moteTotal + 1
        end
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
        local ty = 0
        while ty < L.H and not LB.isFloor(LB.tileAt(L, at, ty)) do
            ty = ty + 1
        end
        if ty >= L.H then
            error(("level %s has no floor in column %d"):format(levelId, at))
        end
        self.player.x, self.player.y = at * L.T, ty * L.T - creature.h
        self:snapCamera()
    end
    return self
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

function World:updateEntities(dt)
    local p = self.player
    for _, e in ipairs(self.level.entities) do
        if e.enemy and e.alive then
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
    if overlap(p, L.goal) then
        self.status = "won"
        self:emit("goal", L.goal.x + L.goal.w / 2, L.goal.y)
    end
end

-- input: the game's InputState.
function World:step(input, dt)
    self.eventCount = 0
    if self.status ~= "running" then
        return
    end
    self.frame = self.frame + 1
    self.time = self.time + dt
    self.invuln = math.max(0, self.invuln - dt)

    local ctl = self.ctl or {}
    self.ctl = ctl
    ctl.x = (input:down("right") and 1 or 0) - (input:down("left") and 1 or 0)
    ctl.jump, ctl.jumpHeld = input:pressed("jump"), input:down("jump")
    ctl.ability, ctl.down = input:pressed("ability"), input:down("down")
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
    if self.status == "running" then
        self:updateLanterns()
    end
    Camera.update(self.camera, self:cameraFocus(), self.camBounds, config.camera, dt)
end

function World:snapshot()
    local p = self.player
    local enemies = {}
    for _, e in ipairs(self.level.entities) do
        if e.enemy and e.alive then
            enemies[#enemies + 1] =
                { kind = e.kind, x = floor(e.x), y = floor(e.y), w = e.w, h = e.h }
        end
    end
    return {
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
    }
end

return World
