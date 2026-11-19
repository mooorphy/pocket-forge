-- Replay codec: per-frame action bitmasks (bit i-1 = the game's i-th
-- action), run-length encoded, stored as a Lua table literal:
--   { version, seed, opts, frames, input = { { count, mask }, ... }, expect }
-- `expect` is the final snapshot; see Replay.match.
local bit = require("bit")

local Replay = {}

Replay.MAX_ACTIONS = 31

function Replay.mask(raw, names)
    local m = 0
    for i, a in ipairs(names) do
        if raw[a] then
            m = bit.bor(m, bit.lshift(1, i - 1))
        end
    end
    return m
end

-- Fills out (reused, to avoid per-frame allocations) from a mask.
function Replay.unmask(m, out, names)
    for i, a in ipairs(names) do
        out[a] = bit.band(m, bit.lshift(1, i - 1)) ~= 0
    end
    return out
end

-- masks: array of numbers -> array of { count, mask }
function Replay.encode(masks)
    local runs = {}
    for _, m in ipairs(masks) do
        local last = runs[#runs]
        if last and last[2] == m then
            last[1] = last[1] + 1
        else
            runs[#runs + 1] = { 1, m }
        end
    end
    return runs
end

function Replay.decode(runs)
    local masks = {}
    for _, r in ipairs(runs) do
        for _ = 1, r[1] do
            masks[#masks + 1] = r[2]
        end
    end
    return masks
end

local function sortedKeys(t)
    local keys = {}
    for k in pairs(t) do
        keys[#keys + 1] = k
    end
    table.sort(keys, function(a, b)
        return tostring(a) < tostring(b)
    end)
    return keys
end

local function isInteger(v)
    return v == math.floor(v) and math.abs(v) < 2 ^ 53
end

local function serialize(v, indent)
    local t = type(v)
    if t == "number" then
        return isInteger(v) and string.format("%d", v) or string.format("%.17g", v)
    elseif t == "string" then
        return string.format("%q", v)
    elseif t == "boolean" then
        return tostring(v)
    elseif t ~= "table" then
        error("cannot serialize " .. t)
    end
    local inner = indent .. "    "
    if #v > 0 then
        local parts, flat = {}, true
        for i, item in ipairs(v) do
            parts[i] = serialize(item, inner)
            flat = flat and type(item) ~= "table"
        end
        if flat then
            return "{ " .. table.concat(parts, ", ") .. " }"
        end
        return "{\n" .. inner .. table.concat(parts, ",\n" .. inner) .. ",\n" .. indent .. "}"
    end
    local lines = {}
    for i, k in ipairs(sortedKeys(v)) do
        local key = type(k) == "string" and k:match("^[%a_][%w_]*$") and k
            or ("[" .. serialize(k, inner) .. "]")
        lines[i] = inner .. key .. " = " .. serialize(v[k], inner) .. ","
    end
    if #lines == 0 then
        return "{}"
    end
    return "{\n" .. table.concat(lines, "\n") .. "\n" .. indent .. "}"
end

function Replay.serialize(rep)
    return "return " .. serialize(rep, "") .. "\n"
end

local function compare(actual, expected, path)
    if type(expected) == "table" and type(actual) == "number" then
        if expected.min and actual < expected.min then
            return false, ("%s: %s < min %s"):format(path, actual, expected.min)
        end
        if expected.max and actual > expected.max then
            return false, ("%s: %s > max %s"):format(path, actual, expected.max)
        end
        return true
    end
    if type(expected) == "table" then
        if type(actual) ~= "table" then
            return false, ("%s: %s, expected a table"):format(path, tostring(actual))
        end
        for _, k in ipairs(sortedKeys(expected)) do
            local ok, msg = compare(actual[k], expected[k], path .. "." .. tostring(k))
            if not ok then
                return false, msg
            end
        end
        return true
    end
    if actual ~= expected then
        return false, ("%s: %s, expected %s"):format(path, tostring(actual), tostring(expected))
    end
    return true
end

-- Does a snapshot match the expected one? Only keys present in `expect` are
-- compared (a hand-written expect may be a subset); values must be equal,
-- except that { min = a, max = b } against a number is a range. Returns
-- ok, message naming the first mismatching key path.
function Replay.match(snapshot, expect)
    return compare(snapshot, expect, "snapshot")
end

return Replay
