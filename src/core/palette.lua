-- Palette helpers: hex colours to RGB float tables, and ramps a colour can
-- be shifted along (light and shade in generated sprites). The colours
-- themselves belong to the game (src/game/palette.lua).
local Palette = {}

-- "#RRGGBB" -> { r, g, b } in 0..1.
function Palette.rgb(hex)
    local r, g, b = hex:match("^#(%x%x)(%x%x)(%x%x)$")
    if not r then
        error(("bad colour %q, expected #RRGGBB"):format(tostring(hex)))
    end
    return { tonumber(r, 16) / 255, tonumber(g, 16) / 255, tonumber(b, 16) / 255 }
end

-- hex: name -> "#RRGGBB"; ramps: ramp name -> ordered colour names, dark to
-- light. Returns a palette: name -> rgb, P.hex, P[rampName] -> rgb list and
-- P.shift(colour, steps).
function Palette.build(hex, ramps)
    local P = { hex = hex }
    for name, value in pairs(hex) do
        P[name] = Palette.rgb(value)
    end
    local rampOf, indexOf = {}, {}
    for rampName, names in pairs(ramps or {}) do
        local ramp = {}
        for i, name in ipairs(names) do
            local c = P[name] or error(("ramp %s: unknown colour %q"):format(rampName, name))
            ramp[i] = c
            rampOf[c], indexOf[c] = ramp, i
        end
        P[rampName] = ramp
    end
    -- Moves a colour by `by` steps along its ramp (clamped); colours outside
    -- every ramp pass through.
    function P.shift(c, by)
        local ramp = rampOf[c]
        if not ramp then
            return c
        end
        return ramp[math.max(1, math.min(#ramp, indexOf[c] + by))]
    end
    return P
end

return Palette
