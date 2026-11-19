-- Key/value save data in two slots. Each slot is plain text with a sequence
-- number and an Adler-32 checksum; writes alternate between the slots, so a
-- write cut off by a power loss only ever breaks the older one. Loading
-- takes the valid slot with the highest sequence; a bad or missing slot
-- never raises. The game decides the keys. Pure: src/engine/storage.lua
-- reads and writes the files.
--
-- Keys: letters, digits, "_" and ".". Values: numbers, booleans, strings
-- without line breaks.
local bit = require("bit")

local Save = {}

local KEY = "^[%w_%.]+$"

function Save.checksum(text)
    local a, b = 1, 0
    for i = 1, #text do
        a = (a + text:byte(i)) % 65521
        b = (b + a) % 65521
    end
    return bit.tohex(bit.bor(bit.lshift(b, 16), a))
end

-- Shortest text that reads back as the same number.
local function numberText(n)
    local s = ("%.14g"):format(n)
    if tonumber(s) ~= n then
        s = ("%.17g"):format(n)
    end
    return s
end

local function encodeValue(key, v)
    local kind = type(v)
    if kind == "number" then
        return "n" .. numberText(v)
    elseif kind == "boolean" then
        return v and "b1" or "b0"
    elseif kind == "string" and not v:find("[\r\n]") then
        return "s" .. v
    end
    error(("save key %q: cannot store %s %q"):format(key, kind, tostring(v)))
end

local function decodeValue(text)
    local tag, rest = text:sub(1, 1), text:sub(2)
    if tag == "n" then
        return tonumber(rest)
    elseif tag == "b" and (rest == "0" or rest == "1") then
        return rest == "1"
    elseif tag == "s" then
        return rest
    end
end

local function checkKey(k)
    if type(k) ~= "string" or not k:match(KEY) then
        error(("save key %q: use letters, digits, _ and ."):format(tostring(k)))
    end
end

function Save.encode(seq, values)
    local keys = {}
    for k in pairs(values) do
        checkKey(k)
        keys[#keys + 1] = k
    end
    table.sort(keys)
    local lines = { ("seq=%d"):format(seq) }
    for _, k in ipairs(keys) do
        lines[#lines + 1] = k .. "=" .. encodeValue(k, values[k])
    end
    local body = table.concat(lines, "\n") .. "\n"
    return body .. "sum=" .. Save.checksum(body) .. "\n"
end

-- Returns seq, values, or nil when the text is missing, cut off or altered.
function Save.decode(text)
    if type(text) ~= "string" then
        return nil
    end
    local body, sum = text:match("^(.*\n)sum=(%x+)\n?$")
    if not body or Save.checksum(body) ~= sum then
        return nil
    end
    local seq = tonumber(body:match("^seq=(%d+)\n"))
    if not seq then
        return nil
    end
    local values = {}
    for key, raw in body:gmatch("([%w_%.]+)=([^\n]*)\n") do
        if key ~= "seq" then
            local v = decodeValue(raw)
            if v == nil then
                return nil
            end
            values[key] = v
        end
    end
    return seq, values
end

local Store = {}
Store.__index = Store

-- Opens the save from the two slot texts (each may be nil).
function Save.open(textA, textB)
    local seqA, valuesA = Save.decode(textA)
    local seqB, valuesB = Save.decode(textB)
    local seq, values = 0, {}
    if seqA and (not seqB or seqA >= seqB) then
        seq, values = seqA, valuesA
    elseif seqB then
        seq, values = seqB, valuesB
    end
    return setmetatable({ seq = seq, values = values, dirty = false }, Store)
end

function Store:get(key, default)
    local v = self.values[key]
    if v == nil then
        return default
    end
    return v
end

-- Marks the save as changed only when the value differs.
function Store:set(key, value)
    if self.values[key] ~= value then
        checkKey(key)
        encodeValue(key, value)
        self.values[key] = value
        self.dirty = true
    end
end

-- Returns the slot index (1 or 2) and text to write when something
-- changed since the last call, else nil. The slot follows the sequence, so
-- the newest valid slot is never the one being overwritten.
function Store:pending()
    if not self.dirty then
        return nil
    end
    self.dirty = false
    self.seq = self.seq + 1
    return self.seq % 2 + 1, Save.encode(self.seq, self.values)
end

return Save
