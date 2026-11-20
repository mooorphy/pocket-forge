-- Levels as code: a level definition calls builder helpers that paint a
-- tile grid and place the start, the goal, checkpoints and entities. Genre
-- code with no game content: the game adds its own entity helpers through
-- `extend`.
--
-- Tiles: "." air, "#" ground, "-" one-way platform (solid from above),
-- "^" hazard. Coordinates are tiles; `top` is the row a thing stands on.
--
-- Level definition:
--   { id = "test", name = "Test", W = 120, H = 20, build = function(b) ... end }
local LevelBuilder = {}

LevelBuilder.AIR = "."
LevelBuilder.GROUND = "#"
LevelBuilder.PLATFORM = "-"
LevelBuilder.HAZARD = "^"

-- opts:
--   T           tile size in px
--   goal        { w, h } of the goal box
--   checkpoint  { w, h } of a checkpoint box
--   extend      optional function(b, L) adding the game's entity helpers
-- Returns the level: { id, name, W, H, T, grid, start, starts, goal, goals,
-- checkpoints, entities, caches }.
function LevelBuilder.build(def, opts)
    local T, W, H = opts.T, def.W, def.H
    local grid = {}
    for y = 1, H do
        local row = {}
        for x = 1, W do
            row[x] = LevelBuilder.AIR
        end
        grid[y] = row
    end
    local L = {
        id = def.id,
        name = def.name,
        W = W,
        H = H,
        T = T,
        grid = grid,
        starts = {},
        goals = {},
        checkpoints = {},
        entities = {},
        caches = {}, -- regions only the ability reaches (b.cache)
    }

    local function set(x, y, c)
        if x >= 0 and x < W and y >= 0 and y < H then
            grid[y + 1][x + 1] = c
        end
    end

    local b = {}
    -- Solid ground from row `top` down to the bottom, columns x0..x1.
    function b.ground(x0, x1, top)
        for x = x0, x1 do
            for y = top, H - 1 do
                set(x, y, LevelBuilder.GROUND)
            end
        end
    end
    -- Clears columns x0..x1 from top to bottom: falling in leaves the level.
    function b.pit(x0, x1)
        for x = x0, x1 do
            for y = 0, H - 1 do
                set(x, y, LevelBuilder.AIR)
            end
        end
    end
    function b.plat(x0, x1, y)
        for x = x0, x1 do
            set(x, y, LevelBuilder.PLATFORM)
        end
    end
    function b.block(x0, x1, y0, y1, c)
        for x = x0, x1 do
            for y = y0, y1 do
                set(x, y, c or LevelBuilder.GROUND)
            end
        end
    end
    -- Clears a rectangle to air: caves start solid and get carved out.
    function b.carve(x0, x1, y0, y1)
        b.block(x0, x1, y0, y1, LevelBuilder.AIR)
    end
    function b.hazard(x0, x1, y)
        for x = x0, x1 do
            set(x, y, LevelBuilder.HAZARD)
        end
    end
    -- Start: feet at the left edge of column tx on row `top`.
    function b.start(tx, top)
        L.starts[#L.starts + 1] = { x = tx * T, y = top * T }
    end
    function b.goal(tx, top)
        local g = opts.goal
        L.goals[#L.goals + 1] = { x = tx * T, y = top * T - g.h, w = g.w, h = g.h }
    end
    -- Checkpoint box with its respawn point (feet) at the same column.
    function b.checkpoint(tx, top)
        local c = opts.checkpoint
        L.checkpoints[#L.checkpoints + 1] = {
            x = tx * T + math.floor((T - c.w) / 2),
            y = top * T - c.h,
            w = c.w,
            h = c.h,
            spawn = { x = tx * T, y = top * T },
            active = false,
        }
    end
    -- Generic entity: a box plus game fields. `collect` entities must be
    -- reachable (the level check proves it); `walker` entities need floor
    -- below them (the level check verifies it).
    function b.entity(kind, x, y, w, h, fields)
        local e = { kind = kind, x = x, y = y, w = w, h = h }
        for k, v in pairs(fields or {}) do
            e[k] = v
        end
        L.entities[#L.entities + 1] = e
        return e
    end
    -- An optional cache: the collectibles in the tile region x0..x1,
    -- y0..y1 must be reachable with the creature's ability but not
    -- without it. The level check proves it.
    function b.cache(x0, y0, x1, y1)
        L.caches[#L.caches + 1] = { x0 = x0, y0 = y0, x1 = x1, y1 = y1 }
    end
    if opts.extend then
        opts.extend(b, L)
    end

    def.build(b)
    L.start = L.starts[1]
    L.goal = L.goals[1]
    return L
end

-- Outside the level: walls left and right, open sky above, air below (so
-- a body can fall out of the bottom).
function LevelBuilder.tileAt(L, tx, ty)
    if tx < 0 or tx >= L.W then
        return LevelBuilder.GROUND
    end
    if ty < 0 or ty >= L.H then
        return LevelBuilder.AIR
    end
    return L.grid[ty + 1][tx + 1]
end

function LevelBuilder.isSolid(c)
    return c == LevelBuilder.GROUND
end

-- Something to stand on.
function LevelBuilder.isFloor(c)
    return c == LevelBuilder.GROUND or c == LevelBuilder.PLATFORM
end

function LevelBuilder.isHazard(c)
    return c == LevelBuilder.HAZARD
end

return LevelBuilder
