-- Volume levels (config.audio.levels, level 1 is off) and the mute toggle.
local config = require("src.config")

local Volume = {}

function Volume.count()
    return #config.audio.levels
end

-- A level read from a save: a valid level, else the default.
function Volume.normalize(level)
    if type(level) == "number" and level >= 1 and level <= Volume.count() and level % 1 == 0 then
        return level
    end
    return config.audio.defaultLevel
end

-- Next level for a menu: 1, 2, ..., count, 1, ...
function Volume.cycle(level)
    return level % Volume.count() + 1
end

-- Master volume for a level; muted is silent whatever the level.
function Volume.master(level, muted)
    if muted then
        return 0
    end
    return config.audio.levels[Volume.normalize(level)]
end

return Volume
