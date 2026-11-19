-- Stub game logic (pure, no love): move a small sprite around one screen
-- and collect every mote before the time runs out. A is a short dash.
-- opts.start = { x, y } and opts.motes = { { x, y }, ... } replace the
-- defaults (sims and scenes use them for fixed layouts).
local rng = require("src.core.rng")
local config = require("src.game.config")

local World = {}
World.__index = World

local function overlaps(ax, ay, aw, ah, bx, by, bw, bh)
    return ax < bx + bw and bx < ax + aw and ay < by + bh and by < ay + ah
end

local function blocked(x, y, size)
    local f = config.field
    if x < f.x or y < f.y or x + size > f.x + f.w or y + size > f.y + f.h then
        return true
    end
    for _, w in ipairs(config.walls) do
        if overlaps(x, y, size, size, w.x, w.y, w.w, w.h) then
            return true
        end
    end
    return false
end

-- Seeded mote positions away from walls, the start and each other.
local function placeMotes(random, start)
    local c, f, size = config.motes, config.field, config.motes.size
    local motes = {}
    local tries = 0
    while #motes < c.count do
        tries = tries + 1
        assert(tries < 1000, "no room for the motes")
        local x = math.floor(f.x + c.margin + random() * (f.w - 2 * c.margin - size))
        local y = math.floor(f.y + c.margin + random() * (f.h - 2 * c.margin - size))
        local ok = not blocked(x - c.margin, y - c.margin, size + 2 * c.margin)
            and math.abs(x - start.x) + math.abs(y - start.y) > 40
        for _, m in ipairs(motes) do
            ok = ok and math.abs(x - m.x) + math.abs(y - m.y) > 30
        end
        if ok then
            motes[#motes + 1] = { x = x, y = y, taken = false }
        end
    end
    return motes
end

function World.new(seed, opts)
    opts = opts or {}
    local start = opts.start or config.player.start
    local self = setmetatable({
        frame = 0,
        time = 0,
        status = "running",
        score = 0,
        x = start.x,
        y = start.y,
        faceX = 1,
        faceY = 0,
        dashT = 0,
        dashCooldown = 0,
        events = {},
    }, World)
    if opts.motes then
        self.motes = {}
        for i, m in ipairs(opts.motes) do
            self.motes[i] = { x = m[1], y = m[2], taken = false }
        end
    else
        self.motes = placeMotes(rng.mulberry32(seed), start)
    end
    return self
end

local function emit(self, name)
    self.events[#self.events + 1] = name
end

-- Moves along one axis in 1 px substeps so walls stop the sprite flush.
local function move(self, dx, dy)
    local size = config.player.size
    local dist = math.abs(dx + dy)
    local sx, sy = dx > 0 and 1 or dx < 0 and -1 or 0, dy > 0 and 1 or dy < 0 and -1 or 0
    while dist > 0 do
        local s = math.min(1, dist)
        local nx, ny = self.x + sx * s, self.y + sy * s
        if blocked(nx, ny, size) then
            -- Walls sit on whole pixels: end flush against them.
            local fx = sx > 0 and math.floor(nx) or sx < 0 and math.ceil(nx) or nx
            local fy = sy > 0 and math.floor(ny) or sy < 0 and math.ceil(ny) or ny
            if not blocked(fx, fy, size) then
                self.x, self.y = fx, fy
            end
            return
        end
        self.x, self.y = nx, ny
        dist = dist - s
    end
end

-- One fixed step. input: InputState with left, right, up, down, dash.
function World:step(input, dt)
    for i = #self.events, 1, -1 do
        self.events[i] = nil
    end
    if self.status ~= "running" then
        return
    end
    self.frame = self.frame + 1
    self.time = self.time + dt
    local p = config.player

    local dx = (input:down("right") and 1 or 0) - (input:down("left") and 1 or 0)
    local dy = (input:down("down") and 1 or 0) - (input:down("up") and 1 or 0)
    if dx ~= 0 or dy ~= 0 then
        self.faceX, self.faceY = dx, dy
    end

    self.dashCooldown = math.max(0, self.dashCooldown - dt)
    self.dashT = math.max(0, self.dashT - dt)
    if input:pressed("dash") and self.dashCooldown == 0 then
        self.dashT, self.dashCooldown = p.dashTime, p.dashCooldown
        emit(self, "dash")
    end

    local speed = p.speed
    if self.dashT > 0 then
        speed, dx, dy = p.dashSpeed, self.faceX, self.faceY
    end
    local norm = (dx ~= 0 and dy ~= 0) and math.sqrt(0.5) or 1
    move(self, dx * speed * norm * dt, 0)
    move(self, 0, dy * speed * norm * dt)

    local ms = config.motes.size
    for _, m in ipairs(self.motes) do
        if not m.taken and overlaps(self.x, self.y, p.size, p.size, m.x, m.y, ms, ms) then
            m.taken = true
            self.score = self.score + 1
            emit(self, "pickup")
        end
    end

    if self.score == #self.motes then
        self.status = "won"
        emit(self, "won")
    elseif self.time >= config.timeLimit then
        self.status = "lost"
        emit(self, "lost")
    end
end

function World:timeLeft()
    return math.max(0, config.timeLimit - self.time)
end

function World:snapshot()
    return {
        frame = self.frame,
        status = self.status,
        score = self.score,
        time = self.time,
        x = self.x,
        y = self.y,
    }
end

return World
