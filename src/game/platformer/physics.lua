-- Platformer body physics: run with acceleration, gravity, jump with coyote
-- time, jump buffer and jump cut, max fall speed, and optional moves read
-- from the physics table:
--   dash   = { speed, time, cooldown }  horizontal burst, also in the air,
--                                       once per air time; it pauses the
--                                       jump arc, so its timing never costs
--                                       distance
--   crouch = { h, speed }               while down is held on the ground:
--                                       the box is h tall (feet stay put)
--                                       and moves at most `speed`; no jump
--                                       or dash; it stands up again only
--                                       where there is room
-- Collision against a level's tile grid (src/game/platformer/
-- level_builder.lua) and its platform entities `L.plats` (optional, see
-- src/game/platformer/platforms.lua): one-way platforms { x, y, w, dx, dy,
-- solid } that the game moves before each step by (dx, dy). A body that
-- lands on one rides it (`b.ride`) and is carried along. Without a level
-- the body moves in free space (jump reach). Bodies are { x, y, w, h }
-- boxes with x, y at the top left.
local LB = require("src.game.platformer.level_builder")

local floor, min, max = math.floor, math.min, math.max

local Physics = {}

function Physics.newBody(x, y, w, h)
    return {
        x = x,
        y = y,
        w = w,
        h = h,
        vx = 0,
        vy = 0,
        facing = 1,
        onGround = false,
        wasGround = false,
        coyote = 0,
        buffer = 0,
        dashT = 0, -- > 0 while dashing
        dashCd = 0,
        dashVy = 0, -- vertical speed the dash paused, restored after it
        canDash = true,
        standH = h, -- height when not crouching
        crouching = false,
        ride = nil, -- the platform entity it stands on
    }
end

local function approach(v, target, step)
    if v < target then
        return min(target, v + step)
    end
    return max(target, v - step)
end

local function solid(L, tx, ty)
    return LB.isSolid(LB.tileAt(L, tx, ty))
end

-- Moves by dx and stops at solid tiles.
function Physics.moveX(b, dx, L)
    b.x = b.x + dx
    if not L or dx == 0 then
        return
    end
    local T = L.T
    local top = floor(b.y / T)
    local bottom = floor((b.y + b.h - 0.001) / T)
    local tx = dx > 0 and floor((b.x + b.w - 0.001) / T) or floor(b.x / T)
    for ty = top, bottom do
        if solid(L, tx, ty) then
            b.x = dx > 0 and tx * T - b.w or (tx + 1) * T
            b.vx = 0
            return
        end
    end
end

-- The highest solid platform entity the body's feet passed onto while
-- moving down from prevBottom, or nil.
local function platformLanding(b, L, prevBottom)
    local plats = L.plats
    if not plats then
        return nil
    end
    local bottom, best = b.y + b.h, nil
    for i = 1, #plats do
        local p = plats[i]
        if
            p.solid
            and b.x < p.x + p.w
            and b.x + b.w > p.x
            and bottom >= p.y
            and prevBottom <= max(p.y, p.y - p.dy) + 0.5
            and (not best or p.y < best.y)
        then
            best = p
        end
    end
    return best
end

-- Moves by dy, lands on solid tiles, on one-way platforms it was above and
-- on solid platform entities it was above (then rides them), bumps its
-- head on solid tiles. Sets onGround.
function Physics.moveY(b, dy, L)
    local prevBottom = b.y + b.h
    b.y = b.y + dy
    b.onGround = false
    b.ride = nil
    if not L or dy == 0 then
        return
    end
    local T = L.T
    local left = floor(b.x / T)
    local right = floor((b.x + b.w - 0.001) / T)
    if dy > 0 then
        local ty = floor((b.y + b.h - 0.001) / T)
        local landY
        for tx = left, right do
            local c = LB.tileAt(L, tx, ty)
            if LB.isSolid(c) or (c == LB.PLATFORM and prevBottom <= ty * T + 0.5) then
                landY = ty * T
                break
            end
        end
        local p = platformLanding(b, L, prevBottom)
        if p and (not landY or p.y < landY) then
            landY = p.y
            b.ride = p
        end
        if landY then
            b.y = landY - b.h
            b.vy = 0
            b.onGround = true
        end
    else
        local ty = floor(b.y / T)
        for tx = left, right do
            if solid(L, tx, ty) then
                b.y = (ty + 1) * T
                b.vy = 0
                return
            end
        end
    end
end

-- True when the body, grown to height h with its feet in place, overlaps
-- no solid tile.
function Physics.fits(b, L, h)
    if not L then
        return true
    end
    local T = L.T
    local top = floor((b.y + b.h - h) / T)
    local bottom = floor((b.y + b.h - 0.001) / T)
    for ty = top, bottom do
        for tx = floor(b.x / T), floor((b.x + b.w - 0.001) / T) do
            if solid(L, tx, ty) then
                return false
            end
        end
    end
    return true
end

-- Changes the height, feet in place.
local function setHeight(b, h)
    b.y = b.y + b.h - h
    b.h = h
end

local function noop() end

-- Carries a riding body along with its platform's last move; walls and
-- ceilings still stop it.
local function carry(b, L)
    local p = b.ride
    if not p or not p.solid then
        return
    end
    Physics.moveX(b, p.dx, L)
    local onGround = b.onGround
    if p.y - b.h ~= b.y then
        Physics.moveY(b, p.y - b.h - b.y, L)
    end
    b.onGround, b.ride = onGround, p
end

-- One fixed step; platform entities must already have moved. ctl: { x =
-- -1 | 0 | 1, jump (pressed), jumpHeld, ability (pressed), down (held) }.
-- emit(name) reports "jump", "dash" and "land".
function Physics.step(b, P, ctl, L, dt, emit)
    emit = emit or noop
    carry(b, L)
    b.coyote = b.onGround and P.coyote or max(0, b.coyote - dt)
    b.buffer = ctl.jump and P.buffer or max(0, b.buffer - dt)
    b.dashCd = max(0, b.dashCd - dt)

    local crouch = P.crouch
    if crouch then
        local want = ctl.down and b.onGround and b.dashT <= 0
        if want and not b.crouching then
            setHeight(b, crouch.h)
            b.crouching = true
        elseif not want and b.crouching and Physics.fits(b, L, b.standH) then
            setHeight(b, b.standH)
            b.crouching = false
        end
        if b.crouching then
            b.buffer = 0
        end
    end

    local dash = P.dash
    if
        dash
        and ctl.ability
        and not b.crouching
        and b.canDash
        and b.dashT <= 0
        and b.dashCd <= 0
    then
        if ctl.x ~= 0 then
            b.facing = ctl.x
        end
        b.dashT, b.canDash, b.dashVy = dash.time, false, b.onGround and 0 or b.vy
        emit("dash")
    end

    if b.dashT > 0 then
        b.dashT = b.dashT - dt
        b.vx, b.vy = b.facing * dash.speed, 0
        if b.dashT <= 0 then
            b.dashCd = dash.cooldown
            b.vx, b.vy = b.facing * P.run, b.dashVy
        end
    else
        if ctl.x ~= 0 then
            b.facing = ctl.x
        end
        local speed = b.crouching and crouch.speed or P.run
        b.vx = approach(b.vx, ctl.x * speed, (b.onGround and P.accelGround or P.accelAir) * dt)
        if b.buffer > 0 and (b.onGround or b.coyote > 0) then
            b.vy, b.buffer, b.coyote = -P.jump, 0, 0
            emit("jump")
        end
        local cut = (b.vy < 0 and not ctl.jumpHeld) and P.jumpCut or 1
        b.vy = min(P.maxFall, b.vy + P.gravity * cut * dt)
    end

    local fallSpeed = b.vy
    Physics.moveX(b, b.vx * dt, L)
    Physics.moveY(b, b.vy * dt, L)
    if b.onGround then
        b.canDash = true
        if not b.wasGround and fallSpeed > P.landSpeed then
            emit("land")
        end
    end
    b.wasGround = b.onGround
end

return Physics
