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

-- Whole-number scale and top-left offset of the internal canvas on a w x h
-- screen (black borders around it). Pure, so every handheld's screen can
-- be checked in a unit test.
function screen.layout(w, h)
    local s = math.max(1, math.floor(math.min(w / config.VW, h / config.VH)))
    return s, math.floor((w - config.VW * s) / 2), math.floor((h - config.VH * s) / 2)
end

-- Draws the internal canvas into the active target of size w x h.
local function present(w, h)
    love.graphics.clear(0, 0, 0, 1)
    local s, x, y = screen.layout(w, h)
    love.graphics.setColor(1, 1, 1)
    love.graphics.draw(screen.canvas, x, y, 0, s, s)
end

function screen.finish()
    love.graphics.setCanvas()
    present(love.graphics.getDimensions())
end

local composed = {} -- "WxH" -> canvas

-- The internal canvas as a w x h screen shows it, borders included (shot
-- mode's previews of other handhelds). Returns the composed canvas.
function screen.compose(w, h)
    local key = w .. "x" .. h
    composed[key] = composed[key] or love.graphics.newCanvas(w, h)
    love.graphics.setCanvas(composed[key])
    present(w, h)
    love.graphics.setCanvas()
    return composed[key]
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
