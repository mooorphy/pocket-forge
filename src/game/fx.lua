-- Event particles (visual only, never read by gameplay): a spark burst
-- when a mote is taken, a puff when an enemy is defeated, dust on a hard
-- landing. A preallocated pool, its own seeded RNG, updated in step, so
-- shots and replays show the same particles.
local config = require("src.game.config")
local rng = require("src.core.rng")

local Fx = {}
Fx.__index = Fx

-- Event type -> particle kind.
local KIND = {
    mote = "spark",
    stomp = "puff",
    defeat = "puff",
    land = "dust",
    shatter = "puff", -- a thorn pod
    ["break"] = "dust", -- a crumbling branch falls
}

-- Events with a bigger show: several kinds, { kind, count } each.
local BURSTS = {
    -- Shadow wisps fly off and the stolen light leaks out of the core.
    bossHit = { { "wisp", 20 }, { "spark", 16 }, { "puff", 10 } },
    -- The last hit: the beast bursts and its stolen light pours out.
    bossDown = { { "wisp", 34 }, { "spark", 34 }, { "puff", 16 } },
    goal = { { "spark", 24 } }, -- the great lantern lights
    bossWall = { { "shock", 10 }, { "dust", 8 } },
    bossCharge = { { "dust", 5 } },
    doorShut = { { "dust", 8 } },
}
local NONE = {}

function Fx.new()
    local self = setmetatable({ pool = {}, random = rng.mulberry32(config.fx.seed) }, Fx)
    for i = 1, config.fx.max do
        self.pool[i] =
            { on = false, x = 0, y = 0, vx = 0, vy = 0, life = 0, max = 1, kind = "spark" }
    end
    return self
end

-- Takes the first free particle; when all are busy the burst is cut short.
function Fx:spawn(kind, x, y, angle, speed)
    for _, p in ipairs(self.pool) do
        if not p.on then
            local c = config.fx[kind]
            p.on, p.kind, p.x, p.y = true, kind, x, y
            p.vx, p.vy = math.cos(angle) * speed, math.sin(angle) * speed
            p.life, p.max = c.life, c.life
            return
        end
    end
end

-- count: particles in the burst (default the kind's own count).
function Fx:burst(kind, x, y, count)
    local c, random = config.fx[kind], self.random
    count = count or c.count
    for i = 1, count do
        local angle
        if kind == "dust" then
            -- Out to both sides along the ground.
            angle = (i % 2 == 0 and 0 or math.pi) + (random() - 0.5) * 0.6
        else
            angle = (i + random() * 0.5) / count * 2 * math.pi
        end
        self:spawn(kind, x, y, angle, c.speed * (0.6 + random() * 0.4))
    end
end

-- Call once per step, after the world stepped.
function Fx:update(world, dt)
    for i = 1, world.eventCount do
        local e = world.events[i]
        local kind = KIND[e.type]
        if kind then
            self:burst(kind, e.x, e.y)
        end
        for _, b in ipairs(BURSTS[e.type] or NONE) do
            self:burst(b[1], e.x, e.y, b[2])
        end
    end
    for _, p in ipairs(self.pool) do
        if p.on then
            p.life = p.life - dt
            if p.life <= 0 then
                p.on = false
            else
                p.vy = p.vy + config.fx[p.kind].gravity * dt
                p.x, p.y = p.x + p.vx * dt, p.y + p.vy * dt
            end
        end
    end
end

-- Sprite frame: 1 while young, 2 in the second half of its life.
function Fx.frame(p)
    return p.life > p.max / 2 and 1 or 2
end

return Fx
