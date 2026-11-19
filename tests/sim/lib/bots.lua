-- Reactive sim bots for the test level (src/game/levels/test.lua). They
-- read positions from the snapshot instead of fixed frame numbers, so the
-- sims survive physics tuning.
local config = require("src.game.config")

local T = config.T

local bots = {}

function bots.width(creature)
    return config.creatures[creature].w
end

local function centre(o, w)
    return o.x + (w or o.w) / 2
end

-- The nearest living enemy in direction dir (1 right, -1 left).
local function nearest(s, w, dir)
    local best, bestD
    for _, e in ipairs(s.enemies) do
        local d = (centre(e) - centre(s, w)) * dir
        if d > -e.w and (not bestD or d < bestD) then
            best, bestD = e, d
        end
    end
    return best, bestD
end

-- Runs right and jumps off the ledge that ends at tile column edgeTx.
-- opts: creature, edgeTx, ability (nil, "dash" at the apex, "glide" held),
-- stop(snapshot) -> true releases everything from then on. Human timing:
-- early (jump this many px before the ideal spot), abilityAt (frames after
-- the jump for the dash press or the start of gliding).
function bots.cross(opts)
    local jumpAt = opts.edgeTx * T - bots.width(opts.creature) - 2 - (opts.early or 0)
    local jumpFrame, prevY, dashed, stopped
    return function(s, frame, t)
        stopped = stopped or (opts.stop and opts.stop(s))
        if stopped then
            return
        end
        t.down("right")
        if not jumpFrame and s.x >= jumpAt then
            jumpFrame = frame
        end
        if jumpFrame then
            t.down("jump")
            local since = frame - jumpFrame
            local due
            if opts.abilityAt then
                due = since >= opts.abilityAt
            else
                due = since > 2 and s.y >= prevY
            end
            if opts.ability == "glide" and (not opts.abilityAt or due) then
                t.down("ability")
            elseif opts.ability == "dash" and not dashed and due then
                t.down("ability")
                dashed = true
            end
        end
        prevY = s.y
    end
end

-- The living enemy closest to the body in either direction.
local function closest(s, w)
    local best, bestD
    for _, e in ipairs(s.enemies) do
        local d = math.abs(centre(e) - centre(s, w))
        if not bestD or d < bestD then
            best, bestD = e, d
        end
    end
    return best
end

-- Bodies overlap vertically by more than a sliver.
local function level(s, h, e)
    return s.y + h > e.y + 2 and s.y < e.y + e.h - 2
end

-- Runs in direction dir; when the nearest enemy is `trigger` px away it
-- jumps and steers over that enemy's centre to land on it. Stops after the
-- first defeat.
function bots.stomp(creature, dir, trigger)
    local w, jumped = bots.width(creature), false
    local run = dir > 0 and "right" or "left"
    return function(s, _, t)
        if s.defeated > 0 then
            return
        end
        if not jumped then
            t.down(run)
            local e, d = nearest(s, w, dir)
            if e and d < trigger then
                t.down("jump")
                jumped = true
            end
            return
        end
        t.down("jump")
        local e = closest(s, w)
        if e then
            local dx = centre(e) - centre(s, w)
            if dx > 1 then
                t.down("right")
            elseif dx < -1 then
                t.down("left")
            end
        end
    end
end

-- Runs in direction dir, jumps when the nearest enemy is `trigger` px away
-- and dashes once the body is level with it. Stops after the first defeat.
function bots.dashThrough(creature, dir, trigger)
    local c = config.creatures[creature]
    local run = dir > 0 and "right" or "left"
    local jumped, dashed = false, false
    return function(s, _, t)
        if s.defeated > 0 then
            return
        end
        t.down(run)
        local e, d = nearest(s, c.w, dir)
        if not jumped then
            if e and d < trigger then
                t.down("jump")
                jumped = true
            end
            return
        end
        t.down("jump")
        if not dashed and e and level(s, c.h, e) then
            t.down("ability")
            dashed = true
        end
    end
end

-- Walks in direction dir until the first hit, then lets go.
function bots.walkUntilHit(dir)
    local run = dir > 0 and "right" or "left"
    return function(s, _, t)
        if s.hearts == config.hearts then
            t.down(run)
        end
    end
end

-- A check that fails as soon as a heart is lost.
function bots.noHits(s)
    if s.hearts < config.hearts then
        return false, ("lost a heart at x %d"):format(s.x)
    end
end

return bots
