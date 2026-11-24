-- Draws the world at 213x160. Placeholder shapes until the game has art
-- (then: one atlas built in Game.load, quads, batches).
local engineConfig = require("src.config")
local config = require("src.game.config")
local P = require("src.game.palette")
local strings = require("src.game.strings")
local ui = require("src.engine.ui.widgets")

local floor = math.floor

local view = {}

function view.draw(world)
    ui.fill(0, 0, engineConfig.VW, engineConfig.VH, P.sky1)
    if world.scene == "title" then
        local t = config.title
        ui.centered(strings.title, t.logoY, P.ui.accent, "big")
        if floor(world.frame / t.blink) % 2 == 0 then
            ui.centered(strings.pressA, t.pressY, P.ui.text)
        end
        return
    end
    local size = config.player.size
    ui.fill(floor(world.x), floor(world.y), size, size, P.accent3)
    ui.text(strings.hint, config.hud.x, config.hud.y, P.ui.text)
end

return view
