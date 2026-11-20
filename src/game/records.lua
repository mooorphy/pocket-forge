-- Lumen's saved data (pure) over a save store (src/core/save.lua): best
-- time (fewest frames) and most motes per level and for the full run,
-- the volume level and mute. Keys: `<level>.time`, `<level>.motes`,
-- `run.time`, `run.motes`, `volume`, `muted`. The store only marks itself
-- changed when a value differs; the caller flushes it.
local Volume = require("src.core.volume")

local Records = {}
Records.__index = Records

function Records.new(store)
    return setmetatable({ store = store }, Records)
end

-- { time = frames or nil, motes = n or nil } for a level id or "run".
function Records:best(id)
    local s = self.store
    return { time = s:get(id .. ".time"), motes = s:get(id .. ".motes") }
end

-- Compares a result with the bests: { time = new best?, motes = new best? }.
-- Writes the new bests only with `write` (a run started at the title).
function Records:submit(id, frames, motes, write)
    local best = self:best(id)
    local new = {
        time = best.time == nil or frames < best.time,
        motes = best.motes == nil or motes > best.motes,
    }
    if write then
        if new.time then
            self.store:set(id .. ".time", frames)
        end
        if new.motes then
            self.store:set(id .. ".motes", motes)
        end
    end
    return new
end

function Records:volume()
    return Volume.normalize(self.store:get("volume"))
end

function Records:setVolume(level)
    self.store:set("volume", Volume.normalize(level))
end

function Records:muted()
    return self.store:get("muted") == true
end

function Records:setMuted(on)
    self.store:set("muted", on and true or false)
end

return Records
