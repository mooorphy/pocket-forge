-- Static level validation. Returns a list of { tx, ty, reason }.
--
-- Structure: one start, one goal, at least one checkpoint, every box in
-- bounds and out of solid tiles, walkers on floor.
--
-- Reachability, for every creature (reach_graph.lua: floor segments and
-- moves simulated with the real physics against the level's tiles):
--   - the start and every checkpoint's spawn stand on floor; every
--     checkpoint is reachable from the start
--   - the goal is reachable from the start and from every checkpoint
--   - every collectible (`collect` entities) is reachable from the start
--   - no dead ends: from every segment reachable from the start the goal
--     is still reachable
--   - every cache (`b.cache`) holds collectibles, they are reachable with
--     the ability, and not even perfect play reaches them without it from
--     anywhere the player gets to without passing through the cache
-- These use a human margin: horizontal speeds (run, dash) divided by
-- opts.margin. They run once the structure is sound. Platform entities
-- (platforms.lua) count as one-way tiles wherever they stand or pass, so
-- a moving platform is reachable along its whole path; their timing,
-- enemies and other moving hazards are left to the sims.
local LB = require("src.game.platformer.level_builder")
local Graph = require("src.game.platformer.reach_graph")
local Platforms = require("src.game.platformer.platforms")

local floor = math.floor

local LevelCheck = {}

local function boxProblems(L, box, label, out)
    local T = L.T
    local tx, ty = floor(box.x / T), floor(box.y / T)
    if box.x < 0 or box.y < 0 or box.x + box.w > L.W * T or box.y + box.h > L.H * T then
        out[#out + 1] = { tx = tx, ty = ty, reason = label .. " out of bounds" }
        return
    end
    for y = ty, floor((box.y + box.h - 0.001) / T) do
        for x = tx, floor((box.x + box.w - 0.001) / T) do
            if LB.isSolid(LB.tileAt(L, x, y)) then
                out[#out + 1] = { tx = x, ty = y, reason = label .. " inside a solid tile" }
                return
            end
        end
    end
end

-- The creature's physics with horizontal speeds divided by margin, and
-- without the dash unless `ability`.
local function physics(P, margin, ability)
    local p = {}
    for k, v in pairs(P) do
        p[k] = v
    end
    p.run = P.run / margin
    if P.dash and ability then
        p.dash = {}
        for k, v in pairs(P.dash) do
            p.dash[k] = v
        end
        p.dash.speed = P.dash.speed / margin
    else
        p.dash = nil
    end
    return p
end

-- The level as the graph sees it: a copy with every platform entity
-- painted as one-way tiles over the air along its path; the level itself
-- when it has none.
local function withPlatforms(L)
    local copy
    for _, e in ipairs(L.entities) do
        if e.platform then
            if not copy then
                copy = {}
                for k, v in pairs(L) do
                    copy[k] = v
                end
                copy.grid = {}
                for y, row in ipairs(L.grid) do
                    copy.grid[y] = { unpack(row) }
                end
            end
            Platforms.cells(e, L.T, function(tx, ty)
                local inside = tx >= 0 and tx < L.W and ty >= 0 and ty < L.H
                if inside and LB.tileAt(copy, tx, ty) == LB.AIR then
                    copy.grid[ty + 1][tx + 1] = LB.PLATFORM
                end
            end)
        end
    end
    return copy or L
end

local function tileOf(L, box)
    return floor((box.x + box.w / 2) / L.T), floor((box.y + box.h / 2) / L.T)
end

-- Every segment with a path into the set `into` (the set included).
local function leadingTo(g, into)
    local back = {}
    for _, seg in ipairs(g.segs) do
        for to in pairs(seg.edges) do
            back[to] = back[to] or {}
            back[to][#back[to] + 1] = seg.id
        end
    end
    local seen, queue = {}, {}
    for id in pairs(into) do
        seen[id] = true
        queue[#queue + 1] = id
    end
    local i = 1
    while i <= #queue do
        for _, from in ipairs(back[queue[i]] or {}) do
            if not seen[from] then
                seen[from] = true
                queue[#queue + 1] = from
            end
        end
        i = i + 1
    end
    return seen
end

-- Columns a move without the ability must start in to matter for a cache:
-- every cache with CACHE_REACH tiles around it (farther than any jump).
local CACHE_REACH = 32

local function cacheWindow(caches)
    local x0, x1 = math.huge, -math.huge
    for _, r in ipairs(caches) do
        x0, x1 = math.min(x0, r.x0 - CACHE_REACH), math.max(x1, r.x1 + CACHE_REACH)
    end
    return { x0, x1 }
end

local function graphProblems(L, c, opts, out)
    local T = L.T
    local function problem(tx, ty, reason, ...)
        out[#out + 1] = { tx = tx, ty = ty, reason = c.id .. ": " .. reason:format(...) }
    end

    -- Targets: the goal first, then the collectibles.
    local targets, items = { L.goal }, {}
    for _, e in ipairs(L.entities) do
        if e.collect then
            targets[#targets + 1] = e
            items[#items + 1] = #targets
        end
    end
    local gopts = { targets = targets, hazardBox = opts.hazardBox }
    local creature = { w = c.w, h = c.h, phys = physics(c.phys, opts.margin, true) }
    local g = Graph.build(L, creature, gopts)

    local s = L.start
    local startSeg = Graph.segAt(g, s.x, s.y)
    if not startSeg then
        problem(floor(s.x / T), floor(s.y / T), "cannot stand at the start")
        return
    end
    local seeds = { startSeg }
    local fromStart = Graph.reach(g, seeds)
    local touched = Graph.touched(g, fromStart)
    if not touched[1] then
        problem(floor(s.x / T), floor(s.y / T), "goal not reachable from the start")
    end
    for k, cp in ipairs(L.checkpoints) do
        local tx, ty = floor(cp.spawn.x / T), floor(cp.spawn.y / T)
        local seg = Graph.segAt(g, cp.spawn.x, cp.spawn.y)
        if not seg then
            problem(tx, ty, "cannot stand at checkpoint %d", k)
        elseif not fromStart[seg] then
            problem(tx, ty, "checkpoint %d not reachable from the start", k)
        else
            seeds[#seeds + 1] = seg
            if not Graph.touched(g, Graph.reach(g, { seg }))[1] then
                problem(tx, ty, "goal not reachable from checkpoint %d", k)
            end
        end
    end
    for _, i in ipairs(items) do
        if not touched[i] then
            local tx, ty = tileOf(L, targets[i])
            problem(tx, ty, "%s not reachable", targets[i].kind)
        end
    end

    local finishing = leadingTo(g, Graph.touching(g, 1))
    for id in pairs(fromStart) do
        if not finishing[id] then
            local seg = g.segs[id]
            problem(seg.x0, seg.row, "dead end: the goal is not reachable from here")
        end
    end

    local plain
    for _, region in ipairs(L.caches) do
        local inside = {}
        for _, i in ipairs(items) do
            local tx, ty = tileOf(L, targets[i])
            if tx >= region.x0 and tx <= region.x1 and ty >= region.y0 and ty <= region.y1 then
                inside[#inside + 1] = i
            end
        end
        if #inside == 0 then
            problem(region.x0, region.y0, "cache holds no collectible")
        else
            -- Where the player gets without passing through the cache.
            local avoid = {}
            for _, seg in ipairs(g.segs) do
                for _, i in ipairs(inside) do
                    if seg.stands[i] then
                        avoid[seg.id] = true
                    end
                end
            end
            local outside = {}
            for id in pairs(Graph.reach(g, seeds, avoid)) do
                outside[#outside + 1] = id
            end
            plain = plain
                or Graph.build(L, {
                    w = c.w,
                    h = c.h,
                    phys = physics(c.phys, 1, false),
                }, {
                    targets = targets,
                    hazardBox = opts.hazardBox,
                    window = cacheWindow(L.caches),
                })
            local function hits(seg)
                for _, i in ipairs(inside) do
                    if seg.touches[i] then
                        return true
                    end
                end
                return false
            end
            local reached = false
            for id in pairs(Graph.reach(plain, outside)) do
                reached = reached or hits(plain.segs[id])
            end
            if reached then
                -- Name a segment it is done from in one move, when there is one.
                local from = ""
                for _, id in ipairs(outside) do
                    local seg, direct = plain.segs[id], hits(plain.segs[id])
                    for to in pairs(seg.edges) do
                        direct = direct or (avoid[to] and hits(plain.segs[to]))
                    end
                    if direct then
                        from = (" (from the floor at tile %d,%d)"):format(seg.x0, seg.row)
                        break
                    end
                end
                problem(region.x0, region.y0, "cache reachable without the ability%s", from)
            end
        end
    end
end

-- creatures: list of { id, w, h, phys }. opts.margin: horizontal speeds
-- are divided by it (default 1); opts.hazardBox: the part of a hazard
-- tile that hurts (default the whole tile).
function LevelCheck.check(L, creatures, opts)
    local out = {}
    opts = { margin = opts and opts.margin or 1, hazardBox = opts and opts.hazardBox }
    local function count(list, label, wanted)
        if #list ~= wanted then
            out[#out + 1] = {
                tx = 0,
                ty = 0,
                reason = ("expected %d %s, found %d"):format(wanted, label, #list),
            }
        end
    end
    count(L.starts, "start", 1)
    count(L.goals, "goal", 1)
    if #L.checkpoints < 1 then
        out[#out + 1] = { tx = 0, ty = 0, reason = "expected at least one checkpoint" }
    end
    for _, s in ipairs(L.starts) do
        for _, c in ipairs(creatures) do
            boxProblems(
                L,
                { x = s.x, y = s.y - c.h, w = c.w, h = c.h },
                "start (" .. c.id .. ")",
                out
            )
        end
    end
    for _, g in ipairs(L.goals) do
        boxProblems(L, g, "goal", out)
    end
    for _, cp in ipairs(L.checkpoints) do
        boxProblems(L, cp, "checkpoint", out)
    end
    for _, e in ipairs(L.entities) do
        boxProblems(L, e, e.kind, out)
        if e.walker then
            local tx, ty = floor((e.x + e.w / 2) / L.T), floor((e.y + e.h) / L.T)
            if not LB.isFloor(LB.tileAt(L, tx, ty)) then
                out[#out + 1] = { tx = tx, ty = ty, reason = e.kind .. " has no floor below it" }
            end
        end
    end
    if #out == 0 then
        local seen = withPlatforms(L)
        for _, c in ipairs(creatures) do
            graphProblems(seen, c, opts, out)
        end
    end
    return out
end

return LevelCheck
