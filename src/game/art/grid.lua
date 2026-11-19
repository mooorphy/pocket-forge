-- Colour grids for art painted pixel by pixel (tiles, backdrop layers,
-- glows), in the format src/core/sprite_kit.lua returns:
-- { w, h, [y * w + x + 1] = rgb or false }. With `wrap`, x wraps around
-- the width, so a layer drawn side by side has no seam.
local floor = math.floor

local Grid = {}

function Grid.new(w, h, wrap)
    local g = { w = w, h = h, wrap = wrap or false }
    for i = 1, w * h do
        g[i] = false
    end
    return g
end

function Grid.set(g, x, y, c)
    x, y = floor(x + 0.5), floor(y + 0.5)
    if g.wrap then
        x = x % g.w
    end
    if x >= 0 and y >= 0 and x < g.w and y < g.h then
        g[y * g.w + x + 1] = c
    end
end

function Grid.get(g, x, y)
    if g.wrap then
        x = x % g.w
    end
    if x < 0 or y < 0 or x >= g.w or y >= g.h then
        return false
    end
    return g[y * g.w + x + 1]
end

return Grid
