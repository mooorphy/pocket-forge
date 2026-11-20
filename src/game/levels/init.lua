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

-- The run: the levels a game from the title plays, in order.
levels.run = { "edge", "roots", "grove" }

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

local moteCounts = {}

-- How many motes a level holds (built once, then cached).
function levels.moteCount(id)
    local n = moteCounts[id]
    if not n then
        n = 0
        for _, e in ipairs(levels.build(id).entities) do
            if e.kind == "mote" then
                n = n + 1
            end
        end
        moteCounts[id] = n
    end
    return n
end

-- The motes of every level of the run.
function levels.runMoteCount()
    local n = 0
    for _, id in ipairs(levels.run) do
        n = n + levels.moteCount(id)
    end
    return n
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
