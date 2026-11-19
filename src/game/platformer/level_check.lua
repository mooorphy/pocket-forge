-- Static level validation: one start, one goal, at least one checkpoint,
-- every box in bounds and out of solid tiles, walkers on floor, and every
-- gap on the main path clearable by every creature (src/game/platformer/
-- reach.lua) with a safety margin over perfect play. Gaps inside
-- `optional` ranges need only one creature.
-- Returns a list of { tx, ty, reason }.
--
-- Limits: a gap is a run of columns without any floor tile, measured
-- between the topmost floor of its edge columns. Tunnels and ceilings are
-- not checked; the sims cover them.
local LB = require("src.game.platformer.level_builder")
local Reach = require("src.game.platformer.reach")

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

-- Topmost floor row of a column, or nil when the column has none.
local function surface(L, x)
    for y = 0, L.H - 1 do
        if LB.isFloor(LB.tileAt(L, x, y)) then
            return y
        end
    end
    return nil
end

local function isOptional(L, x0, x1)
    for _, r in ipairs(L.optional) do
        if x0 >= r.x0 and x1 <= r.x1 then
            return true
        end
    end
    return false
end

local function gapProblems(L, creatures, margin, out)
    local T = L.T
    local x = 1
    while x < L.W do
        if surface(L, x) == nil and surface(L, x - 1) ~= nil then
            local x0 = x
            while x < L.W and surface(L, x) == nil do
                x = x + 1
            end
            if x < L.W then
                local fromTop = surface(L, x0 - 1)
                local dh = (fromTop - surface(L, x)) * T
                local failed = {}
                for _, c in ipairs(creatures) do
                    local need = ((x - x0) * T - c.w) * margin
                    local reach = Reach.best(c.phys, dh)
                    if reach < need then
                        failed[#failed + 1] = ("%s reaches %.1f px, needs %.1f with margin %.2f"):format(
                            c.id,
                            reach,
                            need,
                            margin
                        )
                    end
                end
                local optional = isOptional(L, x0, x - 1)
                if (#failed > 0 and not optional) or (optional and #failed == #creatures) then
                    out[#out + 1] = {
                        tx = x0,
                        ty = fromTop,
                        reason = ("%sgap of %d tiles: %s"):format(
                            optional and "optional " or "",
                            x - x0,
                            table.concat(failed, "; ")
                        ),
                    }
                end
            end
        else
            x = x + 1
        end
    end
end

-- creatures: list of { id, w, h, phys }. opts.margin: gaps must be
-- clearable with this factor of slack over perfect play (default 1).
function LevelCheck.check(L, creatures, opts)
    local out = {}
    local margin = opts and opts.margin or 1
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
    gapProblems(L, creatures, margin, out)
    return out
end

return LevelCheck
