-- Pixel helpers for procedural sprites: Bayer dither, a position hash, a
-- writable ImageData that takes palette colours and the conversion of a
-- src/core/sprite_kit.lua colour grid.
local dither = require("src.core.dither")

local floor = math.floor

local pixel = {}

-- True when coverage v (0..1) lights pixel x, y in a 4x4 Bayer pattern.
pixel.dither = dither.on
-- Stable pseudo-random value in [0, 1) per position (visual variety only).
pixel.hash = dither.hash

-- Halves round up.
function pixel.round(v)
    return floor(v + 0.5)
end

-- Writable image: set(x, y, colour) with rounding and clipping.
function pixel.image(w, h)
    local data = love.image.newImageData(w, h)
    local img = { w = w, h = h, data = data }
    function img.set(x, y, c)
        x, y = floor(x + 0.5), floor(y + 0.5)
        if c and x >= 0 and y >= 0 and x < w and y < h then
            data:setPixel(x, y, c[1], c[2], c[3], 1)
        end
    end
    function img.clear(x, y)
        if x >= 0 and y >= 0 and x < w and y < h then
            data:setPixel(x, y, 0, 0, 0, 0)
        end
    end
    function img.has(x, y)
        x, y = floor(x + 0.5), floor(y + 0.5)
        if x < 0 or y < 0 or x >= w or y >= h then
            return false
        end
        local _, _, _, a = data:getPixel(x, y)
        return a > 0
    end
    return img
end

-- { w, h, [y * w + x + 1] = rgb or false } -> ImageData.
function pixel.fromGrid(grid)
    local data = love.image.newImageData(grid.w, grid.h)
    for y = 0, grid.h - 1 do
        for x = 0, grid.w - 1 do
            local c = grid[y * grid.w + x + 1]
            if c then
                data:setPixel(x, y, c[1], c[2], c[3], 1)
            end
        end
    end
    return data
end

return pixel
