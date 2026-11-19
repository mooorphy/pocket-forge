-- Save files through love.filesystem (the game's save directory). Inert
-- until play mode calls storage.enable(): in sim, replay, shot and bench
-- reads return nil and writes are dropped, so headless runs stay
-- reproducible and never touch the player's save.
local config = require("src.config")
local Save = require("src.core.save")

local storage = { enabled = false }

function storage.enable()
    storage.enabled = true
end

function storage.read(name)
    if not storage.enabled or not love.filesystem.getInfo(name) then
        return nil
    end
    return love.filesystem.read(name)
end

function storage.write(name, text)
    if not storage.enabled then
        return
    end
    local ok, err = love.filesystem.write(name, text)
    if not ok then
        print(("save %s not written: %s"):format(name, tostring(err)))
    end
end

-- The save store (src/core/save.lua) from the two slots.
function storage.openSave()
    local slots = config.save.slots
    return Save.open(storage.read(slots[1]), storage.read(slots[2]))
end

-- Writes the store into its next slot when something changed.
function storage.flush(store)
    local slot, text = store:pending()
    if slot then
        storage.write(config.save.slots[slot], text)
    end
end

return storage
