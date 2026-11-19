-- Dithered fade: covers the screen with the palette's ink in a 4x4 Bayer
-- pattern, 16 levels. Each level is one tiny repeating texture, so a cover
-- is a single draw call. The game owns the timing and passes the amount.
local config = require("src.config")
local P = require("src.game.palette")

local fade = {}

local BAYER = { 0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5 }
local LEVELS = 16

local tiles, quad

local function build()
    tiles = {}
    for n = 1, LEVELS do
        local data = love.image.newImageData(4, 4)
        for i, v in ipairs(BAYER) do
            if v < n then
                data:setPixel((i - 1) % 4, math.floor((i - 1) / 4), 1, 1, 1, 1)
            end
        end
        local img = love.graphics.newImage(data)
        img:setFilter("nearest", "nearest")
        img:setWrap("repeat", "repeat")
        tiles[n] = img
    end
    quad = love.graphics.newQuad(0, 0, config.VW, config.VH, 4, 4)
end

-- amount 0 (clear) .. 1 (fully covered).
function fade.draw(amount)
    local level = math.floor(amount * LEVELS + 0.5)
    if level <= 0 then
        return
    end
    if not tiles then
        build()
    end
    local lg = love.graphics
    lg.setColor(P.ui.ink)
    lg.draw(tiles[math.min(level, LEVELS)], quad, 0, 0)
    lg.setColor(1, 1, 1)
end

return fade
