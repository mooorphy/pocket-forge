-- Packs ImageData sprites into one Image (shelf packing, 1px padding) and
-- returns quads and sizes by name. One atlas keeps draw calls low.
local atlas = {}

local DEFAULT_MAX_W = 256

-- entries: array of { name = string, data = ImageData }. maxW: row width
-- before packing wraps (default 256); a wider entry gets a row of its own.
function atlas.build(entries, maxW)
    maxW = maxW or DEFAULT_MAX_W
    local places, x, y, rowH, width = {}, 0, 0, 0, 0
    for i, e in ipairs(entries) do
        local w, h = e.data:getDimensions()
        if x > 0 and x + w > maxW then
            x, y, rowH = 0, y + rowH + 1, 0
        end
        places[i] = { x = x, y = y, w = w, h = h }
        x = x + w + 1
        rowH = math.max(rowH, h)
        width = math.max(width, x)
    end
    local sheet = love.image.newImageData(math.max(1, width), math.max(1, y + rowH))
    for i, e in ipairs(entries) do
        local p = places[i]
        sheet:paste(e.data, p.x, p.y, 0, 0, p.w, p.h)
    end
    local image = love.graphics.newImage(sheet)
    image:setFilter("nearest", "nearest")
    local quads, sizes = {}, {}
    local sw, sh = image:getDimensions()
    for i, e in ipairs(entries) do
        local p = places[i]
        quads[e.name] = love.graphics.newQuad(p.x, p.y, p.w, p.h, sw, sh)
        sizes[e.name] = { w = p.w, h = p.h }
    end
    return { image = image, quads = quads, sizes = sizes }
end

return atlas
