-- Palette presets: hex colours to RGB float tables, ramps a colour can be
-- shifted along (light and shade in generated sprites) and the UI roles the
-- engine's widgets use. The preset itself belongs to the game
-- (src/game/palette.lua):
--
--   {
--       name = "Night",
--       colors = { ink = "#07060F", gold = "#F2B33D", ... },
--       ramps = { GOLD = { "goldDark", "gold", "goldLight" } }, -- dark to light
--       ui = {
--           frame = "FRAME", -- ramp, >= 3 colours: window frame shadow, mid, light
--           fill = "PANEL",  -- ramp, >= 3 colours: window fill, top band, band edge
--           text = "white", dim = "grey", accent = "gold", -- colour names
--           ink = "ink",     -- outlines, overlays, fades, chip text
--       },
--   }
local Palette = {}

local RESERVED = { hex = true, shift = true, ui = true, name = true }
local UI_RAMPS = { "frame", "fill" }
local UI_COLORS = { "text", "dim", "accent", "ink" }

-- "#RRGGBB" -> { r, g, b } in 0..1.
function Palette.rgb(hex)
    local r, g, b = tostring(hex):match("^#(%x%x)(%x%x)(%x%x)$")
    if not r then
        error(("bad colour %q, expected #RRGGBB"):format(tostring(hex)))
    end
    return { tonumber(r, 16) / 255, tonumber(g, 16) / 255, tonumber(b, 16) / 255 }
end

local function sortedKeys(t)
    local keys = {}
    for k in pairs(t) do
        keys[#keys + 1] = k
    end
    table.sort(keys)
    return keys
end

-- Returns a palette: P[colour] -> rgb, P[ramp] -> rgb list, P.hex, P.name,
-- P.ui (frame and fill as rgb lists, the rest rgb) and P.shift(colour,
-- steps). Errors list every problem in the preset.
function Palette.build(preset)
    local problems = {}
    local function problem(fmt, ...)
        problems[#problems + 1] = fmt:format(...)
    end
    local colors, ramps, ui = preset.colors or {}, preset.ramps or {}, preset.ui
    local P = { hex = colors, name = preset.name }
    for _, name in ipairs(sortedKeys(colors)) do
        if RESERVED[name] then
            problem("colour %q: reserved name", name)
        else
            local ok, rgb = pcall(Palette.rgb, colors[name])
            if ok then
                P[name] = rgb
            else
                problem("colour %q: %q is not #RRGGBB", name, tostring(colors[name]))
            end
        end
    end
    local rampOf, indexOf = {}, {}
    for _, rampName in ipairs(sortedKeys(ramps)) do
        if colors[rampName] or RESERVED[rampName] then
            problem("ramp %q: name already used", rampName)
        else
            local ramp = {}
            for i, name in ipairs(ramps[rampName]) do
                local c = colors[name] and P[name]
                if not c then
                    problem("ramp %s: unknown colour %q", rampName, tostring(name))
                else
                    ramp[i] = c
                    rampOf[c], indexOf[c] = ramp, i
                end
            end
            P[rampName] = ramp
        end
    end
    P.ui = {}
    if type(ui) ~= "table" then
        problem("ui: missing (frame, fill, text, dim, accent, ink)")
        ui = {}
    end
    for _, role in ipairs(UI_RAMPS) do
        local ramp = ramps[ui[role]] and P[ui[role]]
        if not ramp or #ramp < 3 then
            problem("ui.%s: must name a ramp with at least 3 colours", role)
        end
        P.ui[role] = ramp
    end
    for _, role in ipairs(UI_COLORS) do
        local c = colors[ui[role]] and P[ui[role]]
        if not c then
            problem("ui.%s: must name a colour", role)
        end
        P.ui[role] = c
    end
    if #problems > 0 then
        error("palette " .. tostring(preset.name) .. ":\n" .. table.concat(problems, "\n"), 2)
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
