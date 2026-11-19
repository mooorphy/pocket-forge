-- Internal-resolution canvas, drawn with integer scaling and letterboxing.
local config = require("src.config")

local screen = {}

function screen.init()
    love.graphics.setDefaultFilter("nearest", "nearest")
    screen.canvas = love.graphics.newCanvas(config.VW, config.VH)
end

function screen.begin()
    love.graphics.setCanvas(screen.canvas)
    love.graphics.clear(0, 0, 0, 1)
    love.graphics.setColor(1, 1, 1)
end

function screen.finish()
    love.graphics.setCanvas()
    love.graphics.clear(0, 0, 0)
    local w, h = love.graphics.getDimensions()
    local s = math.max(1, math.floor(math.min(w / config.VW, h / config.VH)))
    local x = math.floor((w - config.VW * s) / 2)
    local y = math.floor((h - config.VH * s) / 2)
    love.graphics.setColor(1, 1, 1)
    love.graphics.draw(screen.canvas, x, y, 0, s, s)
end

-- Encodes a canvas to PNG at a path relative to the working directory.
function screen.savePng(canvas, path, scale)
    local src = canvas
    if scale and scale ~= 1 then
        src = love.graphics.newCanvas(canvas:getWidth() * scale, canvas:getHeight() * scale)
        love.graphics.setCanvas(src)
        love.graphics.clear(0, 0, 0, 0)
        love.graphics.setColor(1, 1, 1)
        love.graphics.draw(canvas, 0, 0, 0, scale, scale)
        love.graphics.setCanvas()
    end
    local data = src:newImageData():encode("png")
    local f = assert(io.open(path, "wb"))
    f:write(data:getString())
    f:close()
end

return screen
