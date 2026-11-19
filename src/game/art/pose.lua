-- Hand-pixelled sprites from parts: each part is rows of letters, each
-- letter a sprite-kit material; a pose places parts with offsets, drawn in
-- order. A def is { w, h, origin = { x, y }, parts = { name = rows } }.
-- Letter "e" is an eye pixel that a pose with `blink` closes to "W".
local SpriteKit = require("src.core.sprite_kit")

local Pose = {}

local function stamp(a, rows, letters, x0, y0, blink)
    for y, row in ipairs(rows) do
        for x = 1, #row do
            local ch = row:sub(x, x)
            if ch == "e" and blink then
                ch = "W"
            end
            local mat = letters[ch]
            if mat then
                a.set(x0 + x - 1, y0 + y - 1, mat)
            end
        end
    end
end

-- pose: list of { partName, x, y }, optional blink. Returns a colour grid.
function Pose.render(def, pose, kit, letters)
    return SpriteKit.render(def.w, def.h, kit, function(a)
        for _, part in ipairs(pose) do
            local rows = def.parts[part[1]] or error("pose: unknown part " .. tostring(part[1]))
            stamp(a, rows, letters, def.origin[1] + part[2], def.origin[2] + part[3], pose.blink)
        end
    end)
end

return Pose
