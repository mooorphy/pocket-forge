-- Platform entities for the physics (`L.plats`, see physics.lua): one-way
-- platforms that move or break. Genre code, pure. An entity carries the
-- fields the physics reads ({ x, y, w, h, dx, dy, solid }) plus its kind:
--   platform = "mover"     back and forth between (x0, y0) and (x1, y1)
--                          (px, top left) at `speed` px/s, resting `pause`
--                          s at each end; `phase` s shifts it along. The
--                          position is a function of time, in whole px, so
--                          sims and replays reproduce and a rider does not
--                          jitter against it.
--   platform = "crumbler"  solid until a body rides it, then shakes for
--                          cfg.shake s, falls (not solid, `drop` px below
--                          its place) and is gone; cfg.regrow s after it
--                          fell it comes back, once no body is in its place.
local floor, abs, max, sqrt = math.floor, math.abs, math.max, math.sqrt

local Platforms = {}

-- Fresh motion and state fields on a platform entity.
function Platforms.init(e)
    e.dx, e.dy, e.solid = 0, 0, true
    if e.platform == "mover" then
        e.x, e.y = Platforms.pathAt(e, 0)
    else
        e.state, e.t, e.drop, e.vy = "solid", 0, 0, 0
    end
end

-- A mover's top-left position at time t (s).
function Platforms.pathAt(e, t)
    local dx, dy = e.x1 - e.x0, e.y1 - e.y0
    local travel = sqrt(dx * dx + dy * dy) / e.speed
    local f = 0
    if travel > 0 then
        local u = (t + e.phase) % (2 * (travel + e.pause))
        if u < e.pause then
            f = 0
        elseif u < e.pause + travel then
            f = (u - e.pause) / travel
        elseif u < 2 * e.pause + travel then
            f = 1
        else
            f = 1 - (u - 2 * e.pause - travel) / travel
        end
    end
    return floor(e.x0 + dx * f + 0.5), floor(e.y0 + dy * f + 0.5)
end

local function inPlace(e, b)
    return b.x < e.x + e.w and b.x + b.w > e.x and b.y < e.y + e.h and b.y + b.h > e.y
end

-- One step at time t (s, the step's end). body: the body that may ride
-- it. cfg: the crumbler timing { shake, regrow, gravity }. Returns the
-- name of what happened ("crumble" when it starts shaking, "break" when it
-- falls, "regrow"), or nil.
function Platforms.update(e, t, dt, body, cfg)
    if e.platform == "mover" then
        local x, y = Platforms.pathAt(e, t)
        e.dx, e.dy, e.x, e.y = x - e.x, y - e.y, x, y
        return nil
    end
    e.t = e.t + dt
    if e.state == "solid" then
        e.t = 0
        if body.ride == e then
            e.state = "shake"
            return "crumble"
        end
    elseif e.state == "shake" then
        if e.t >= cfg.shake then
            e.state, e.t, e.solid, e.vy = "fall", 0, false, 0
            return "break"
        end
    else
        if e.state == "fall" then
            e.vy = e.vy + cfg.gravity * dt
            e.drop = e.drop + e.vy * dt
        end
        if e.t >= cfg.regrow and not inPlace(e, body) then
            e.state, e.t, e.solid, e.drop = "solid", 0, true, 0
            return "regrow"
        end
    end
    return nil
end

-- Calls fn(tx, ty) for every tile the platform's top passes through:
-- where it stands (crumbler) or every position along its path (mover).
-- The level check paints these as one-way tiles. Tiles may repeat.
function Platforms.cells(e, T, fn)
    local function row(x, y)
        local ty = floor(y / T)
        for tx = floor(x / T), floor((x + e.w - 1) / T) do
            fn(tx, ty)
        end
    end
    if e.platform ~= "mover" then
        row(e.x, e.y)
        return
    end
    local dx, dy = e.x1 - e.x0, e.y1 - e.y0
    local n = max(abs(dx), abs(dy), 1)
    for i = 0, n do
        row(e.x0 + dx * i / n, e.y0 + dy * i / n)
    end
end

return Platforms
