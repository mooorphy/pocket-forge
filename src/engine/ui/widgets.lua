-- UI widgets in the palette's UI roles (src/core/palette.lua): windows with
-- a bevelled frame, text, a vertical menu and chips, in Silkscreen at the
-- internal resolution. Anything that blinks takes the game's frame counter,
-- never the clock, so screenshots are reproducible.
local config = require("src.config")
local P = require("src.game.palette")
local font = require("src.engine.render.font")

local floor = math.floor

local ui = {}

-- Silkscreen at 8 px: capitals occupy rows 4-8 of the 10 px line.
ui.CAP_OFFSET = 4
ui.CAP_HEIGHT = 5
-- The 16 px "big" font: capitals occupy rows 7-16.
ui.BIG_CAP_OFFSET = 7
ui.BIG_CAP_HEIGHT = 10

local BLINK_FRAMES = 12 -- arrow on and off time in menus
local MENU_GAP = 4 -- px between menu lines

function ui.fill(x, y, w, h, color, alpha)
    local lg = love.graphics
    lg.setColor(color[1], color[2], color[3], alpha or 1)
    lg.rectangle("fill", x, y, w, h)
end

function ui.text(s, x, y, color, kind)
    local lg = love.graphics
    lg.setFont(font.get(kind or "regular"))
    lg.setColor(color or P.ui.text)
    lg.print(s, floor(x), floor(y))
end

function ui.width(s, kind)
    return font.get(kind or "regular"):getWidth(s)
end

-- Centered on cx (default: screen centre).
function ui.centered(s, y, color, kind, cx)
    ui.text(s, (cx or config.VW / 2) - floor(ui.width(s, kind) / 2), y, color, kind)
end

-- Centered on cx, wrapped at `width`; returns the number of lines.
function ui.paragraph(s, y, width, color, kind, cx)
    local lg = love.graphics
    local f = font.get(kind or "regular")
    local _, lines = f:getWrap(s, width)
    cx = cx or config.VW / 2
    lg.setFont(f)
    lg.setColor(color or P.ui.dim)
    for i, line in ipairs(lines) do
        lg.print(line, floor(cx - f:getWidth(line) / 2), floor(y + (i - 1) * f:getHeight()))
    end
    return #lines
end

-- Darkens everything drawn so far.
function ui.overlay(alpha)
    ui.fill(0, 0, config.VW, config.VH, P.ui.ink, alpha)
end

-- Window: ink rounded outline, a 2 px frame lit from the top left, the fill
-- with a lighter band across its top third.
function ui.window(x, y, w, h)
    local frame, fill, ink = P.ui.frame, P.ui.fill, P.ui.ink
    ui.fill(x + 2, y + 2, w - 4, h - 4, fill[1])
    ui.fill(x + 3, y + 3, w - 6, floor((h - 6) / 3), fill[2])
    ui.fill(x + 3, y + 3, w - 6, 1, fill[3])
    ui.fill(x + 2, y, w - 4, 1, ink)
    ui.fill(x + 2, y + h - 1, w - 4, 1, ink)
    ui.fill(x, y + 2, 1, h - 4, ink)
    ui.fill(x + w - 1, y + 2, 1, h - 4, ink)
    ui.fill(x + 1, y + 1, 1, 1, ink)
    ui.fill(x + w - 2, y + 1, 1, 1, ink)
    ui.fill(x + 1, y + h - 2, 1, 1, ink)
    ui.fill(x + w - 2, y + h - 2, 1, 1, ink)
    ui.fill(x + 2, y + 1, w - 4, 1, frame[3])
    ui.fill(x + 1, y + 2, 1, h - 4, frame[3])
    ui.fill(x + 2, y + h - 2, w - 4, 1, frame[1])
    ui.fill(x + w - 2, y + 2, 1, h - 4, frame[1])
    ui.fill(x + 2, y + 2, w - 4, 1, frame[2])
    ui.fill(x + 2, y + h - 3, w - 4, 1, frame[2])
    ui.fill(x + 2, y + 2, 1, h - 4, frame[2])
    ui.fill(x + w - 3, y + 2, 1, h - 4, frame[2])
end

-- Height in px of a menu with n items.
function ui.menuHeight(n)
    return n * (ui.CAP_HEIGHT + MENU_GAP) - MENU_GAP
end

-- Vertical menu, each line centered on cx; `y` is the top of the first
-- line's capitals. The focused item is in the accent colour with a blinking
-- arrow in front; the others are dim. `frame` drives the blink.
function ui.menu(items, focused, cx, y, frame)
    local arrow = ">"
    local arrowW = ui.width(arrow) + 2
    local blink = floor(frame / BLINK_FRAMES) % 2 == 0
    for i, s in ipairs(items) do
        local ty = y + (i - 1) * (ui.CAP_HEIGHT + MENU_GAP) - ui.CAP_OFFSET
        local x = floor(cx - ui.width(s) / 2)
        if i == focused then
            if blink then
                ui.text(arrow, x - arrowW, ty, P.ui.accent)
            end
            ui.text(s, x, ty, P.ui.accent)
        else
            ui.text(s, x, ty, P.ui.dim)
        end
    end
end

-- A row of `max` pips from x, y (top left of the first), the first `n`
-- filled in the accent colour, the rest hollow and dim; a level meter.
-- Returns the row's width.
function ui.pips(x, y, n, max)
    local w, h, gap = 3, ui.CAP_HEIGHT, 2
    for i = 1, max do
        local px = x + (i - 1) * (w + gap)
        if i <= n then
            ui.fill(px, y, w, h, P.ui.accent)
        else
            ui.fill(px, y, w, 1, P.ui.dim)
            ui.fill(px, y + h - 1, w, 1, P.ui.dim)
            ui.fill(px, y + 1, 1, h - 2, P.ui.dim)
            ui.fill(px + w - 1, y + 1, 1, h - 2, P.ui.dim)
        end
    end
    return max * (w + gap) - gap
end

-- Chip: accent pill with ink text, centered on cx; `y` is its top.
function ui.chip(label, cx, y)
    local w, h = ui.width(label) + 6, ui.CAP_HEIGHT + 4
    local x = floor(cx - w / 2)
    ui.fill(x + 1, y, w - 2, h, P.ui.accent)
    ui.fill(x, y + 1, w, h - 2, P.ui.accent)
    ui.text(label, x + 3, y + 2 - ui.CAP_OFFSET, P.ui.ink)
end

return ui
