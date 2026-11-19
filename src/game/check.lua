-- Content checks for `make game-check` (docs/contract.md): every level
-- passes the platformer level check for every creature.
local config = require("src.game.config")
local LevelCheck = require("src.game.platformer.level_check")
local levels = require("src.game.levels")

return function()
    local problems, creatures = {}, levels.creatures()
    for _, def in ipairs(levels.list) do
        for _, p in ipairs(LevelCheck.check(levels.build(def.id), creatures, config.levelCheck)) do
            problems[#problems + 1] = {
                where = ("level %s, tile %d,%d"):format(def.id, p.tx, p.ty),
                reason = p.reason,
            }
        end
    end
    return problems
end
