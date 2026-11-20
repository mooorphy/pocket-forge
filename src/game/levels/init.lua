-- Level registry: definitions in play order and the one way to build them,
-- shared by the world, the game check and tests.
local config = require("src.game.config")
local LevelBuilder = require("src.game.platformer.level_builder")
local entities = require("src.game.levels.entities")

local levels = {}

-- Every level, in play order; the development levels "test" (mechanics)
-- and "climb" (vertical levels, camera) come last and are not part of the
-- run.
levels.list = {
    require("src.game.levels.edge"),
    require("src.game.levels.roots"),
    require("src.game.levels.grove"),
    require("src.game.levels.test"),
    require("src.game.levels.climb"),
}

levels.byId = {}
for _, def in ipairs(levels.list) do
    levels.byId[def.id] = def
end

function levels.build(id)
    local def = levels.byId[id] or error(("unknown level %q"):format(tostring(id)))
    return LevelBuilder.build(def, {
        T = config.T,
        goal = config.greatLantern,
        checkpoint = config.lantern,
        extend = entities,
    })
end

-- The creatures as the level check wants them: { id, w, h, phys }.
function levels.creatures()
    local list = {}
    for _, id in ipairs(config.creatureOrder) do
        local c = config.creatures[id]
        list[#list + 1] = { id = id, w = c.w, h = c.h, phys = c.phys }
    end
    return list
end

return levels
