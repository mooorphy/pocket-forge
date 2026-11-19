-- Picks the creature's animation frame from the physics state and the
-- world's events (visual only, never read by gameplay). Pure and updated
-- in step, so shots and replays show the same frame for the same input.
-- Also keeps the recent positions for the dash afterimages.
local config = require("src.game.config")
local LB = require("src.game.platformer.level_builder")
local creatures = require("src.game.art.creatures")

local floor, abs = math.floor, math.abs

local Anim = {}
Anim.__index = Anim

local HISTORY = 8 -- recent positions kept, more than the oldest ghost needs

function Anim.new()
    local self = setmetatable({
        anim = "idle",
        frame = 1,
        runDist = 0,
        land = 0,
        hurt = 0,
        crouched = 0, -- steps since ducking started
        history = {},
        head = 0,
    }, Anim)
    for i = 1, HISTORY do
        self.history[i] = { x = 0, y = 0, dash = false }
    end
    return self
end

-- True when a solid tile sits just above the body: too low for the
-- standing sprite.
local function lowCeiling(world)
    local p, L = world.player, world.level
    local T = L.T
    local ty = floor((p.y - config.anim.ceilingProbe) / T)
    for tx = floor(p.x / T), floor((p.x + p.w - 0.001) / T) do
        if LB.isSolid(LB.tileAt(L, tx, ty)) then
            return true
        end
    end
    return false
end

local function cycle(count, value)
    return floor(value) % count + 1
end

function Anim:pick(world)
    local c, p, id = config.anim, world.player, world.creatureId
    local has = function(name)
        return creatures.count(id, name) > 0
    end
    if self.hurt > 0 then
        return "hurt", 1
    end
    if p.dashT > 0 and has("dash") then
        return "dash", 1
    end
    if has("crouch") and (p.crouching or (p.onGround and lowCeiling(world))) then
        if abs(p.vx) >= c.runMinSpeed then
            return "crawl", cycle(creatures.count(id, "crawl"), self.runDist / c.runStride)
        end
        if p.crouching and self.crouched <= c.squat then
            return "crouch", 1
        end
        return "crouch", world.frame % c.blinkEvery < c.blinkLength and 3 or 2
    end
    if not p.onGround then
        if p.vy < -c.apexSpeed then
            return "jump", 1
        elseif p.vy > c.apexSpeed then
            return "fall", 1
        end
        return "apex", 1
    end
    if self.land > 0 then
        return "land", 1
    end
    if abs(p.vx) >= c.runMinSpeed then
        return "run", cycle(creatures.count(id, "run"), self.runDist / c.runStride)
    end
    local breath = floor(world.frame / c.breath) % 2
    local blink = world.frame % c.blinkEvery < c.blinkLength and 2 or 0
    return "idle", 1 + breath + blink
end

-- Call once per step, after the world stepped.
function Anim:update(world, dt)
    local c, p = config.anim, world.player
    self.land = math.max(0, self.land - 1)
    self.hurt = math.max(0, self.hurt - 1)
    for i = 1, world.eventCount do
        local t = world.events[i].type
        if t == "land" then
            self.land = c.land
        elseif t == "hurt" then
            self.hurt = c.hurt
        elseif t == "respawn" then
            self.hurt, self.land = 0, 0
        end
    end
    if p.onGround then
        self.runDist = self.runDist + abs(p.vx) * dt
    end
    self.crouched = p.crouching and self.crouched + 1 or 0
    self.head = self.head % HISTORY + 1
    local h = self.history[self.head]
    h.x, h.y, h.dash = p.x, p.y, p.dashT > 0
    self.anim, self.frame = self:pick(world)
end

-- The position `ago` steps back, or nil when the creature was not dashing
-- then.
function Anim:ghost(ago)
    local h = self.history[(self.head - 1 - ago) % HISTORY + 1]
    if h.dash then
        return h.x, h.y
    end
    return nil
end

return Anim
