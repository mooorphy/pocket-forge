-- Reachability of a level for one creature, as a graph.
--
-- Nodes are floor segments: runs of neighbouring floor tiles on one row
-- where the creature stands (its lowest height fits under the ceiling and
-- touches no hazard tile). Anywhere on a segment is reachable from
-- anywhere else on it by walking or crawling.
--
-- Edges are moves simulated with the real physics (reach.lua) from every
-- tile of a segment where the creature can stand upright: a jump straight
-- up, and to both sides a jump with a run-up, a jump from standing, jumps
-- with the dash at the apex or early, and run-up jumps that steer in the
-- air (zigzag, or let go of the direction); from a segment's ends also
-- walking off (straight, zigzag, letting go) and dashing off. A move that
-- touches a hazard or leaves the level is no edge.
--
-- Targets are boxes (goal, collectibles) a creature touches while standing
-- on a segment or during a move from it that lands.
local LB = require("src.game.platformer.level_builder")
local Reach = require("src.game.platformer.reach")

local floor, ceil, max = math.floor, math.ceil, math.max

local Graph = {}

local DASH_FRAMES = { "apex", 6, 14 }
-- Steering in the air: zigzag periods and release times in frames.
local STEER_FRAMES = { 12, 24, 36 }
local WALK_STOP = 6

local function overlap(ax, ay, aw, ah, b)
    return ax < b.x + b.w and ax + aw > b.x and ay < b.y + b.h and ay + ah > b.y
end

-- The tile rows a body of height h with its feet on row `row` occupies.
local function bodyRows(row, h, T)
    return row - ceil(h / T), row - 1
end

local function clear(L, tx, row, h, hazards)
    local y0, y1 = bodyRows(row, h, L.T)
    for ty = y0, y1 do
        local c = LB.tileAt(L, tx, ty)
        if LB.isSolid(c) or (hazards and LB.isHazard(c)) then
            return false
        end
    end
    return true
end

-- The moves tried from a tile where the creature can stand upright.
local function moves(P, leftEdge, rightEdge)
    local list = { { dir = 0, jump = true } }
    for _, dir in ipairs({ -1, 1 }) do
        list[#list + 1] = { dir = dir, jump = true, run = true }
        list[#list + 1] = { dir = dir, jump = true }
        if P.dash then
            for _, at in ipairs(DASH_FRAMES) do
                list[#list + 1] = { dir = dir, jump = true, run = true, dash = at }
            end
        end
        for _, k in ipairs(STEER_FRAMES) do
            list[#list + 1] = { dir = dir, jump = true, run = true, turn = k }
            list[#list + 1] = { dir = dir, jump = true, run = true, stop = k }
        end
        if (dir < 0 and leftEdge) or (dir > 0 and rightEdge) then
            list[#list + 1] = { dir = dir, run = true }
            for _, k in ipairs(STEER_FRAMES) do
                list[#list + 1] = { dir = dir, run = true, turn = k }
            end
            -- Walk-offs start only at the edge, so they need finer release
            -- times than jumps (which start from every tile).
            for k = WALK_STOP, WALK_STOP * 10, WALK_STOP do
                list[#list + 1] = { dir = dir, run = true, stop = k }
            end
            if P.dash then
                list[#list + 1] = { dir = dir, run = true, dash = 1 }
            end
        end
    end
    return list
end

-- creature: { w, h, phys }; phys may differ from the game's (a margin, no
-- ability). opts.window: { x0, x1 }, moves only from tiles in these
-- columns (a question about one region). opts.targets: list of boxes;
-- opts.hazardBox: { x, y, w, h }
-- inside a hazard tile that hurts (default the whole tile).
-- Returns { segs, cells } where segs[i] = { id, row, x0, x1, edges = { [j]
-- = true }, touches = { [target index] = true }, stands = the targets
-- touched by just standing on it } and cells[row * W + tx] is the segment
-- of that tile.
function Graph.build(L, creature, opts)
    local T, W, P = L.T, L.W, creature.phys
    local w, h = creature.w, creature.h
    local lowH = P.crouch and P.crouch.h or h
    local hb = opts.hazardBox or { x = 0, y = 0, w = T, h = T }
    local targets = opts.targets or {}

    local segs, cells, upright = {}, {}, {}
    for row = 1, L.H - 1 do
        local seg
        for tx = 0, W - 1 do
            local ok = LB.isFloor(LB.tileAt(L, tx, row)) and clear(L, tx, row, lowH, true)
            if ok then
                if not seg then
                    seg = { row = row, x0 = tx, x1 = tx, edges = {}, touches = {}, stands = {} }
                    segs[#segs + 1] = seg
                    seg.id = #segs
                end
                seg.x1 = tx
                cells[row * W + tx] = seg.id
                upright[row * W + tx] = clear(L, tx, row, h, false)
            else
                seg = nil
            end
        end
    end

    -- Standing: every target a body on the segment overlaps.
    for _, seg in ipairs(segs) do
        local feet = seg.row * T
        for tx = seg.x0, seg.x1 do
            local hh = upright[seg.row * W + tx] and h or lowH
            for i, t in ipairs(targets) do
                if overlap(tx * T, feet - hh, T, hh, t) then
                    seg.touches[i], seg.stands[i] = true, true
                end
            end
        end
    end

    -- Targets by tile column, so a move frame tests only the few near it.
    local byCol = {}
    for i, t in ipairs(targets) do
        for tx = floor(t.x / T), floor((t.x + t.w - 0.001) / T) do
            byCol[tx] = byCol[tx] or {}
            byCol[tx][#byCol[tx] + 1] = i
        end
    end

    local touched, box = {}, { x = 0, y = 0, w = hb.w, h = hb.h }
    local function visit(b)
        local tx0, tx1 = floor(b.x / T), floor((b.x + b.w - 0.001) / T)
        for ty = floor(b.y / T), floor((b.y + b.h - 0.001) / T) do
            for tx = tx0, tx1 do
                if LB.isHazard(LB.tileAt(L, tx, ty)) then
                    box.x, box.y = tx * T + hb.x, ty * T + hb.y
                    if overlap(b.x, b.y, b.w, b.h, box) then
                        return false
                    end
                end
            end
        end
        for tx = tx0, tx1 do
            local list = byCol[tx]
            if list then
                for _, i in ipairs(list) do
                    if overlap(b.x, b.y, b.w, b.h, targets[i]) then
                        touched[i] = true
                    end
                end
            end
        end
        return true
    end

    -- The segment a landed body stands on: the tile under its centre first.
    local function landedOn(b)
        local row = floor((b.y + b.h) / T + 0.5)
        local c = floor((b.x + b.w / 2) / T)
        local id = cells[row * W + c]
        if id then
            return id
        end
        for tx = floor(b.x / T), floor((b.x + b.w - 0.001) / T) do
            id = cells[row * W + tx]
            if id then
                return id
            end
        end
        return nil
    end

    local win = opts.window
    for _, seg in ipairs(segs) do
        local feet = seg.row * T
        for tx = seg.x0, seg.x1 do
            if upright[seg.row * W + tx] and (not win or (tx >= win[1] and tx <= win[2])) then
                for _, m in ipairs(moves(P, tx == seg.x0, tx == seg.x1)) do
                    local x
                    if m.dir > 0 then
                        x = (tx + 1) * T - w
                    elseif m.dir < 0 then
                        x = tx * T
                    else
                        x = tx * T + floor(max(0, T - w) / 2)
                    end
                    for k in pairs(touched) do
                        touched[k] = nil
                    end
                    local b = Reach.fly(L, P, w, h, x, feet, m, visit)
                    local to = b and landedOn(b)
                    if to then
                        seg.edges[to] = true
                        for k in pairs(touched) do
                            seg.touches[k] = true
                        end
                    end
                end
            end
        end
    end
    return { segs = segs, cells = cells, W = W, T = T }
end

-- The segment a body with its feet at (x, feetY) in px stands on, or nil.
function Graph.segAt(g, x, feetY)
    return g.cells[floor(feetY / g.T + 0.5) * g.W + floor(x / g.T)]
end

-- Every segment reachable from the list `from`, as a set; segments in the
-- set `avoid` are never entered.
function Graph.reach(g, from, avoid)
    local seen, queue = {}, {}
    for _, id in ipairs(from) do
        if not seen[id] and not (avoid and avoid[id]) then
            seen[id] = true
            queue[#queue + 1] = id
        end
    end
    local i = 1
    while i <= #queue do
        for to in pairs(g.segs[queue[i]].edges) do
            if not seen[to] and not (avoid and avoid[to]) then
                seen[to] = true
                queue[#queue + 1] = to
            end
        end
        i = i + 1
    end
    return seen
end

-- Every target touched from a set of segments, as a set of indices.
function Graph.touched(g, set)
    local out = {}
    for id in pairs(set) do
        for k in pairs(g.segs[id].touches) do
            out[k] = true
        end
    end
    return out
end

-- The segments a target is touched from, as a set.
function Graph.touching(g, target)
    local out = {}
    for _, seg in ipairs(g.segs) do
        if seg.touches[target] then
            out[seg.id] = true
        end
    end
    return out
end

return Graph
