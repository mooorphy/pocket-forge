-- Silkscreen (OFL, covers Latin-1) at sizes that render pixel-crisp at the
-- internal resolution: "regular", "bold" and "big".
local config = require("src.config")

local font = {}

local SPECS = {
    regular = { "assets/fonts/Silkscreen-Regular.ttf", config.ui.fontSize },
    bold = { "assets/fonts/Silkscreen-Bold.ttf", config.ui.fontSize },
    big = { "assets/fonts/Silkscreen-Regular.ttf", config.ui.bigFontSize },
}

local loaded = {}

function font.get(kind)
    local f = loaded[kind or "regular"]
    if not f then
        local spec = SPECS[kind or "regular"] or error("unknown font " .. tostring(kind))
        f = love.graphics.newFont(spec[1], spec[2], "mono")
        f:setFilter("nearest", "nearest")
        loaded[kind or "regular"] = f
    end
    return f
end

return font
