-- Follow camera for both axes, in whole pixels.
--
-- Horizontal: the camera sits a whole number of pixels from the followed
-- point, so the creature never shimmers against the screen; the
-- look-ahead in the facing direction shifts at a steady speed after a turn
-- instead of swinging.
--
-- Vertical: in the air the feet may move inside a dead zone band without
-- moving the camera, so a hop never scrolls the screen. On the ground the
-- camera eases at a steady speed until the feet sit on the rest line.
-- After a moment of fast falling it looks down, so the landing comes into
-- view before the creature reaches it.
--
-- Stays inside the level and holds still while locked (bench sweeps, a
-- boss arena).
--
-- focus:  { x, y, facing, grounded, vy }: x the followed point, y the feet,
--         in px; vy the body's vertical speed (positive falls)
-- bounds: { w, h, viewW, viewH } the level and the view in px
-- cfg:    { lookahead, aheadSpeed, rest, deadTop, deadBottom, settleSpeed,
--         lookDown = { minFall, delay, max, speed } } (src/game/config.lua);
--         rest and the dead zone are screen rows of the feet
local floor, min, max = math.floor, math.min, math.max

local Camera = {}

function Camera.new()
    return {
        x = 0,
        y = 0,
        ahead = 0, -- current look-ahead in px
        py = 0, -- precise vertical position, y is its whole-pixel value
        down = 0, -- current look-down in px
        fallT = 0, -- s of fast falling so far
        lock = nil, -- { x, y } holds the camera there
    }
end

local function approach(v, target, step)
    if v < target then
        return min(target, v + step)
    end
    return max(target, v - step)
end

local function clamp(v, hi)
    return max(0, min(hi, v))
end

local function placeX(cam, focus, bounds)
    local maxX = max(0, bounds.w - bounds.viewW)
    local x = floor(focus.x) + floor(cam.ahead + 0.5) - floor(bounds.viewW / 2)
    cam.x = clamp(x, maxX)
end

-- The dead zone as hard limits on the camera: the feet stay between
-- deadTop and deadBottom minus the look-down.
local function placeY(cam, focus, bounds, cfg)
    local maxY = max(0, bounds.h - bounds.viewH)
    local feet = floor(focus.y)
    local py = min(cam.py, feet - cfg.deadTop)
    py = max(py, feet - cfg.deadBottom + floor(cam.down + 0.5))
    cam.py = clamp(py, maxY)
    cam.y = floor(cam.py + 0.5)
end

local function locked(cam)
    if cam.lock then
        cam.x, cam.y, cam.py = cam.lock.x, cam.lock.y, cam.lock.y
        return true
    end
    return false
end

function Camera.update(cam, focus, bounds, cfg, dt)
    if locked(cam) then
        return
    end
    cam.ahead = approach(cam.ahead, focus.facing * cfg.lookahead, cfg.aheadSpeed * dt)
    placeX(cam, focus, bounds)

    local ld = cfg.lookDown
    if not focus.grounded and focus.vy >= ld.minFall then
        cam.fallT = cam.fallT + dt
    else
        cam.fallT = 0
    end
    cam.down = approach(cam.down, cam.fallT >= ld.delay and ld.max or 0, ld.speed * dt)
    if focus.grounded then
        cam.py = approach(cam.py, floor(focus.y) - cfg.rest, cfg.settleSpeed * dt)
    end
    placeY(cam, focus, bounds, cfg)
end

-- Jumps straight to the resting position (level start, respawn).
function Camera.snap(cam, focus, bounds, cfg)
    if locked(cam) then
        return
    end
    cam.ahead, cam.down, cam.fallT = focus.facing * cfg.lookahead, 0, 0
    cam.py = floor(focus.y) - cfg.rest
    placeX(cam, focus, bounds)
    placeY(cam, focus, bounds, cfg)
end

return Camera
