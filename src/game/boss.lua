-- The shadow beast (pure, no love): a round shadow floating just above the
-- arena floor, as a state machine. The world creates it when the arena
-- door shuts, steps it, and decides what a touch means through Boss.open
-- and Boss.harmful.
--
-- Phase 1: wake (after the door shut), prowl (towards the target), crouch
-- (the warning), charge (to a wall), daze (open), flinch (after a hit),
-- retreat (backing off), then prowl again. The third hit starts the roar;
-- when it ends, phase 2 begins.
--
-- Phase 2, in the dark, per lunge of config.boss.patterns: dark (hidden,
-- the safe spots `b.safe` already marked), glint (its eyes show where it
-- will come from), lunge (along the pattern's path), open (it sits on the
-- floor, core showing), then the next lunge; a hit flinches it first. The
-- third hit: down (dissolving), then gone.
local Boss = {}

local SITS = { daze = true, flinch = true, open = true, down = true, gone = true }

-- Floats `hover` px above the floor; dazed, open or flinching it sits on
-- it. The lunge states place it themselves.
local function set(b, state)
    b.state, b.t = state, 0
    b.y = b.arena.floorY - b.h - (SITS[state] and 0 or b.hover)
end

local function centre(o)
    return o.x + o.w / 2
end

-- Where a lunge starts and how it moves: x, y, vx, vy.
function Boss.path(b, cfg, pattern)
    local a = b.arena
    if pattern.kind == "dive" then
        return (a.x0 + a.x1) / 2 - b.w / 2, a.floorY - cfg.diveFrom - b.h, 0, cfg.lunge
    end
    local y = a.floorY - b.h - b.hover
    if pattern.kind == "high" then
        y = a.floorY - cfg.highLift - b.h
    end
    local x = pattern.from < 0 and a.x0 or a.x1 - b.w
    return x, y, -pattern.from * cfg.lunge, 0
end

-- The next lunge: hidden at its start, the spots it misses marked.
local function nextLunge(b, cfg)
    b.pattern = b.pattern % #cfg.patterns + 1
    local p = cfg.patterns[b.pattern]
    set(b, "dark")
    b.x, b.y, b.vx, b.vy = Boss.path(b, cfg, p)
    b.dir = b.vx < 0 and -1 or 1
    local safe = {}
    for _, group in ipairs(p.safe) do
        for _, spot in ipairs(b.arena.spots[group] or {}) do
            safe[#safe + 1] = spot
        end
    end
    b.safe = safe
end

-- arena: { x0, x1, floorY, spots } in px: the inside's left and right
-- edges, the floor the beast floats over, and the spot groups (lists of {
-- x, y }, the feet of a creature standing there). phase: 1 (default) or 2.
function Boss.new(arena, cfg, phase)
    local b = {
        x = arena.x1 - cfg.w - 16,
        w = cfg.w,
        h = cfg.h,
        hover = cfg.hover,
        dir = -1,
        phase = 1,
        hits = 0,
        pattern = 0,
        arena = arena,
    }
    set(b, "wake")
    if phase == 2 then
        b.phase = 2
        nextLunge(b, cfg)
    end
    return b
end

-- Moves by dx and stops at the arena walls; true when it reached one.
local function move(b, dx)
    local a = b.arena
    b.x = b.x + dx
    if b.x <= a.x0 then
        b.x = a.x0
        return true
    elseif b.x + b.w >= a.x1 then
        b.x = a.x1 - b.w
        return true
    end
    return false
end

-- Phase 2's states; returns an event name or nil.
local function updateDark(b, cfg, dt)
    if b.state == "dark" then
        if b.t >= cfg.dark then
            local x, y = b.x, b.y
            set(b, "glint")
            b.x, b.y = x, y
        end
    elseif b.state == "glint" then
        if b.t >= cfg.glint then
            local x, y = b.x, b.y
            set(b, "lunge")
            b.x, b.y = x, y
            return "bossLunge"
        end
    elseif b.state == "lunge" then
        local landed
        if b.vy > 0 then
            b.y = b.y + b.vy * dt
            landed = b.y >= b.arena.floorY - b.h
        else
            landed = move(b, b.vx * dt)
        end
        if landed then
            b.safe = nil
            set(b, "open")
            return "bossWall"
        end
    elseif b.state == "open" or b.state == "flinch" then
        if b.t >= (b.state == "open" and cfg.open or cfg.flinch) then
            nextLunge(b, cfg)
        end
    elseif b.state == "down" then
        if b.t >= cfg.down then
            set(b, "gone")
            return "bossGone"
        end
    end
    return nil
end

-- target: a box { x, y, w, h } (the creature). Returns an event name
-- (bossCharge, bossWall, bossPhase, bossLunge, bossGone) or nil.
function Boss.update(b, cfg, target, dt)
    b.t = b.t + dt
    if b.phase == 2 then
        return updateDark(b, cfg, dt)
    end
    local dx = centre(target) - centre(b)
    if b.state == "wake" then
        b.dir = dx < 0 and -1 or 1
        if b.t >= cfg.wake then
            set(b, "prowl")
        end
    elseif b.state == "prowl" then
        b.dir = dx < 0 and -1 or 1
        if math.abs(dx) <= cfg.prowlStop or b.t >= cfg.prowlTime then
            set(b, "crouch")
        else
            move(b, b.dir * cfg.prowl * dt)
        end
    elseif b.state == "crouch" then
        if b.t >= cfg.crouch then
            set(b, "charge")
            return "bossCharge"
        end
    elseif b.state == "charge" then
        if move(b, b.dir * (cfg.charge + cfg.chargeUp * b.hits) * dt) then
            set(b, "daze")
            return "bossWall"
        end
    elseif b.state == "daze" then
        if b.t >= cfg.daze then
            set(b, "retreat")
        end
    elseif b.state == "flinch" then
        if b.t >= cfg.flinch then
            set(b, "retreat")
        end
    elseif b.state == "retreat" then
        -- Back off the wall it ran into, towards the arena's middle.
        b.dir = centre(b) < (b.arena.x0 + b.arena.x1) / 2 and 1 or -1
        move(b, b.dir * cfg.retreatSpeed * dt)
        if b.t >= cfg.retreat then
            set(b, "prowl")
        end
    elseif b.state == "roar" then
        if b.t >= cfg.roar then
            b.phase, b.hits = 2, 0
            nextLunge(b, cfg)
            return "bossPhase"
        end
    end
    return nil
end

-- Its core shows: a stomp or a dash now is a hit.
function Boss.open(b)
    return b.state == "daze" or b.state == "open"
end

-- Touching it now costs a heart. Backing off after a hit or a daze it is
-- harmless, so a fox that lands beside it after a stomp gets away.
function Boss.harmful(b)
    return b.state == "prowl" or b.state == "crouch" or b.state == "charge" or b.state == "lunge"
end

-- A hit while open: flinch, the roar after phase 1's last hit, down after
-- phase 2's. Returns "bossDown" for the last one, else "bossHit".
function Boss.hit(b, cfg)
    b.hits = b.hits + 1
    if b.hits >= cfg.hits and b.phase == 1 then
        set(b, "roar")
    elseif b.hits >= cfg.hits then
        set(b, "down")
        return "bossDown"
    else
        set(b, "flinch")
    end
    return "bossHit"
end

return Boss
