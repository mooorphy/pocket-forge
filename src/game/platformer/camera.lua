-- Horizontal follow camera. It sits a whole number of pixels from the
-- followed point, so the creature never shimmers against the screen; the
-- look-ahead in the facing direction shifts at a steady speed after a
-- turn instead of swinging. Stays inside the level and holds still while
-- locked (a boss arena). cfg: { lookahead, aheadSpeed } (src/game/config.lua).
local floor = math.floor

local Camera = {}

function Camera.new()
    return { x = 0, ahead = 0, lock = nil }
end

local function place(cam, focusX, levelW, viewW)
    if cam.lock then
        cam.x = cam.lock
        return
    end
    local maxX = math.max(0, levelW - viewW)
    local x = floor(focusX) + floor(cam.ahead + 0.5) - floor(viewW / 2)
    cam.x = math.max(0, math.min(maxX, x))
end

-- focusX: the followed point (usually the creature's centre), in px.
function Camera.update(cam, focusX, facing, levelW, viewW, cfg, dt)
    local want, step = facing * cfg.lookahead, cfg.aheadSpeed * dt
    if cam.ahead < want then
        cam.ahead = math.min(want, cam.ahead + step)
    else
        cam.ahead = math.max(want, cam.ahead - step)
    end
    place(cam, focusX, levelW, viewW)
end

-- Jumps straight to the resting position (level start, respawn).
function Camera.snap(cam, focusX, facing, levelW, viewW, cfg)
    cam.ahead = facing * cfg.lookahead
    place(cam, focusX, levelW, viewW)
end

return Camera
