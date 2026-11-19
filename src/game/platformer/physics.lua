-- Platformer body physics: run with acceleration, gravity, jump with coyote
-- time, jump buffer and jump cut, max fall speed, and two optional
-- abilities read from the physics table:
--   dash  = { speed, time, cooldown }  horizontal burst, also in the air,
--                                      once per air time; it pauses the
--                                      jump arc, so its timing never costs
--                                      distance
--   glide = { fall, brake }            while the ability is held and the
--                                      body falls: max fall speed `fall`
-- Collision against a level's tile grid (src/game/platformer/
-- level_builder.lua); without a level the body moves in free space (jump
-- reach). Bodies are { x, y, w, h } boxes with x, y at the top left.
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
        gliding = false,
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

-- Moves by dy, lands on solid tiles and on one-way platforms it was above,
-- bumps its head on solid tiles. Sets onGround.
function Physics.moveY(b, dy, L)
    local prevBottom = b.y + b.h
    b.y = b.y + dy
    b.onGround = false
    if not L or dy == 0 then
        return
    end
    local T = L.T
    local left = floor(b.x / T)
    local right = floor((b.x + b.w - 0.001) / T)
    if dy > 0 then
        local ty = floor((b.y + b.h - 0.001) / T)
        for tx = left, right do
            local c = LB.tileAt(L, tx, ty)
            if LB.isSolid(c) or (c == LB.PLATFORM and prevBottom <= ty * T + 0.5) then
                b.y = ty * T - b.h
                b.vy = 0
                b.onGround = true
                return
            end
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

local function noop() end

-- One fixed step. ctl: { x = -1 | 0 | 1, jump (pressed), jumpHeld,
-- ability (pressed), abilityHeld }. emit(name) reports "jump", "dash",
-- "glide" (start) and "land".
function Physics.step(b, P, ctl, L, dt, emit)
    emit = emit or noop
    b.coyote = b.onGround and P.coyote or max(0, b.coyote - dt)
    b.buffer = ctl.jump and P.buffer or max(0, b.buffer - dt)
    b.dashCd = max(0, b.dashCd - dt)

    local dash = P.dash
    if dash and ctl.ability and b.canDash and b.dashT <= 0 and b.dashCd <= 0 then
        if ctl.x ~= 0 then
            b.facing = ctl.x
        end
        b.dashT, b.canDash, b.dashVy = dash.time, false, b.onGround and 0 or b.vy
        emit("dash")
    end

    if b.dashT > 0 then
        b.dashT = b.dashT - dt
        b.vx, b.vy, b.gliding = b.facing * dash.speed, 0, false
        if b.dashT <= 0 then
            b.dashCd = dash.cooldown
            b.vx, b.vy = b.facing * P.run, b.dashVy
        end
    else
        if ctl.x ~= 0 then
            b.facing = ctl.x
        end
        b.vx = approach(b.vx, ctl.x * P.run, (b.onGround and P.accelGround or P.accelAir) * dt)
        if b.buffer > 0 and (b.onGround or b.coyote > 0) then
            b.vy, b.buffer, b.coyote = -P.jump, 0, 0
            emit("jump")
        end
        local cut = (b.vy < 0 and not ctl.jumpHeld) and P.jumpCut or 1
        local glide = P.glide and ctl.abilityHeld and b.vy >= 0 and not b.onGround or false
        if glide and not b.gliding then
            emit("glide")
        end
        b.gliding = glide
        b.vy = b.vy + P.gravity * cut * dt
        if glide and b.vy > P.glide.fall then
            b.vy = max(P.glide.fall, b.vy - P.glide.brake * dt)
        else
            b.vy = min(P.maxFall, b.vy)
        end
    end

    local fallSpeed = b.vy
    Physics.moveX(b, b.vx * dt, L)
    Physics.moveY(b, b.vy * dt, L)
    if b.onGround then
        b.canDash = true
        b.gliding = false
        if not b.wasGround and fallSpeed > P.landSpeed then
            emit("land")
        end
    end
    b.wasGround = b.onGround
end

return Physics
