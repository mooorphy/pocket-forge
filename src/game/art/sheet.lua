-- Every piece of generated art as { name, grid }, for the one atlas
-- (view.load) and the sprite sheet scene. Wide layers first so the shelf
-- packing stays compact.
local backdrop = require("src.game.art.backdrop")
local tiles = require("src.game.art.tiles")
local glow = require("src.game.art.glow")
local props = require("src.game.art.props")
local creatures = require("src.game.art.creatures")
local enemies = require("src.game.art.enemies")
local challenge = require("src.game.art.challenge")
local light = require("src.game.art.light")
local beast = require("src.game.art.beast")
local logo = require("src.game.art.logo")

local sheet = {}

sheet.ATLAS_W = 512 -- the parallax layers' width

function sheet.entries()
    local list = {}
    local sources =
        { backdrop, light, logo, tiles, glow, props, creatures, enemies, challenge, beast }
    for _, source in ipairs(sources) do
        for _, e in ipairs(source.entries()) do
            list[#list + 1] = e
        end
    end
    return list
end

return sheet
