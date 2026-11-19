-- Procedural sprites: draw shapes with material names into a mask, then
-- shade it. Each pixel takes a tone of its material from how much it faces
-- the light (top left); empty pixels touching the shape become the outline,
-- tinted on the lit top and left edges and ink on the bottom and right.
-- Pure: returns a colour grid; src/engine/render/pixel.lua turns it into
-- ImageData.
--
-- kit:
--   materials = { fur = { dark, mid, light, highlight }, eye = rgb }
--               -- 3 or 4 tones (highlight defaults to light), or one flat rgb
--   outline   = { fur = rgb } -- tint on the lit edges; default kit.ink
--   ink       = rgb           -- outline on the shaded edges
local floor, ceil = math.floor, math.ceil

local SpriteKit = {}

local function round(v)
    return floor(v + 0.5)
end

local function isFlat(mat)
    return type(mat[1]) == "number"
end

-- Shape helpers handed to the draw function; all take a material name.
local function painter(w, h, mask)
    local a = {}
    function a.set(x, y, id)
        x, y = round(x), round(y)
        if x >= 0 and y >= 0 and x < w and y < h then
            mask[y * w + x + 1] = id
        end
    end
    function a.rect(x, y, rw, rh, id)
        for yy = 0, rh - 1 do
            for xx = 0, rw - 1 do
                a.set(x + xx, y + yy, id)
            end
        end
    end
    function a.disc(cx, cy, r, id)
        for y = floor(cy - r), ceil(cy + r) do
            for x = floor(cx - r), ceil(cx + r) do
                if (x - cx) ^ 2 + (y - cy) ^ 2 <= r * r then
                    a.set(x, y, id)
                end
            end
        end
    end
    function a.ellipse(cx, cy, rx, ry, id)
        for y = floor(cy - ry), ceil(cy + ry) do
            for x = floor(cx - rx), ceil(cx + rx) do
                if ((x - cx) / rx) ^ 2 + ((y - cy) / ry) ^ 2 <= 1 then
                    a.set(x, y, id)
                end
            end
        end
    end
    -- Bresenham line; `thick` widens it to the right.
    function a.line(x0, y0, x1, y1, id, thick)
        x0, y0, x1, y1 = round(x0), round(y0), round(x1), round(y1)
        local dx, sx = math.abs(x1 - x0), x0 < x1 and 1 or -1
        local dy, sy = -math.abs(y1 - y0), y0 < y1 and 1 or -1
        local err = dx + dy
        while true do
            for t = 0, (thick or 1) - 1 do
                a.set(x0 + t, y0, id)
            end
            if x0 == x1 and y0 == y1 then
                break
            end
            local e2 = 2 * err
            if e2 >= dy then
                err = err + dy
                x0 = x0 + sx
            end
            if e2 <= dx then
                err = err + dx
                y0 = y0 + sy
            end
        end
    end
    return a
end

-- draw(a) paints with a.set / rect / disc / ellipse / line. Returns
-- { w, h, [y * w + x + 1] = rgb or false }.
function SpriteKit.render(w, h, kit, draw)
    local mask = {}
    for i = 1, w * h do
        mask[i] = false
    end
    draw(painter(w, h, mask))

    local function at(x, y)
        if x < 0 or y < 0 or x >= w or y >= h then
            return false
        end
        return mask[y * w + x + 1]
    end
    local grid = { w = w, h = h }
    for y = 0, h - 1 do
        for x = 0, w - 1 do
            local id = mask[y * w + x + 1]
            local col = false
            if not id then
                local lit = at(x + 1, y) or at(x, y + 1)
                if lit then
                    col = (kit.outline and kit.outline[lit]) or kit.ink
                elseif at(x - 1, y) or at(x, y - 1) then
                    col = kit.ink
                end
            else
                local mat = kit.materials[id]
                if not mat then
                    error(("sprite: unknown material %q"):format(tostring(id)))
                end
                if isFlat(mat) then
                    col = mat
                else
                    local up, left = not at(x, y - 1), not at(x - 1, y)
                    local score = (up and 1 or 0)
                        + (left and 1 or 0)
                        - (at(x, y + 1) and 0 or 1)
                        - (at(x + 1, y) and 0 or 1)
                    col = mat[2]
                    if up and left and score > 1 then
                        col = mat[4] or mat[3]
                    elseif score > 0 then
                        col = mat[3]
                    elseif score < 0 then
                        col = mat[1]
                    end
                end
            end
            grid[y * w + x + 1] = col
        end
    end
    return grid
end

return SpriteKit
