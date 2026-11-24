-- `make shot SCENE=presets`: one sheet per palette preset in
-- presets/palettes/ (out/shots/presets_<name>.png), for the look check-in
-- and for the /new-game grill. The top shows a small scene in the preset's
-- roles (sky, far and mid layers, ground with foliage, the player, a
-- pickup, spikes and an enemy, a window); the bottom lists every ramp.
-- Draws with plain rectangles: the UI widgets are bound to the game's own
-- palette.
local config = require("src.config")
local roles = require("presets.roles")
local font = require("src.engine.render.font")

local floor, sin = math.floor, math.sin

local sheet = {}

local DIR = "presets/palettes"
local SCENE_H = 84 -- px of the sample scene, the swatches below
local GROUND_Y = 70

local function rect(x, y, w, h, c)
    love.graphics.setColor(c[1], c[2], c[3], 1)
    love.graphics.rectangle("fill", x, y, w, h)
end

local function text(s, x, y, c)
    love.graphics.setFont(font.get("regular"))
    love.graphics.setColor(c[1], c[2], c[3], 1)
    love.graphics.print(s, x, y)
end

-- Hills: a body colour with a lighter top pixel, height per column.
local function layer(P, body, top, base, swing, a, b)
    for x = 0, config.VW - 1 do
        local h = base + floor(swing * sin(x / a) + swing * 0.5 * sin(x / b + 1))
        rect(x, h, 1, SCENE_H - h, P[body])
        rect(x, h, 1, 1, P[top])
    end
end

local function ground(P)
    rect(0, GROUND_Y, config.VW, SCENE_H - GROUND_Y, P.ground2)
    rect(0, SCENE_H - 4, config.VW, 4, P.ground1)
    for x = 0, config.VW - 1 do
        for y = GROUND_Y + 3, SCENE_H - 5 do
            if (x * 7 + y * 3) % 11 == 0 then
                rect(x, y, 1, 1, P.ground3)
            elseif (x * 5 + y * 9) % 23 == 0 then
                rect(x, y, 1, 1, P.ground4)
            end
        end
        rect(x, GROUND_Y, 1, 1, P.foliage3)
        rect(x, GROUND_Y + 1, 1, 1, P.foliage2)
        rect(x, GROUND_Y + 2, 1, 1, P.foliage1)
        if x % 13 == 0 or x % 17 == 3 then
            rect(x, GROUND_Y - 1, 1, 1, P.foliage4)
        end
    end
end

local function player(P, x, y)
    rect(x - 1, y - 1, 10, 10, P.ink)
    rect(x, y, 8, 8, P.accent2)
    rect(x, y, 8, 3, P.accent3)
    rect(x, y + 7, 8, 1, P.accent1)
    rect(x + 1, y + 1, 2, 1, P.accent4)
    rect(x + 5, y + 3, 1, 2, P.ink)
end

local function pickup(P, x, y)
    rect(x - 2, y, 5, 1, P.light1)
    rect(x, y - 2, 1, 5, P.light1)
    rect(x - 1, y - 1, 3, 3, P.light2)
    rect(x, y - 1, 1, 3, P.light3)
    rect(x - 1, y, 3, 1, P.light3)
    rect(x, y, 1, 1, P.light4)
end

local function spikes(P, x, n)
    for i = 0, n - 1 do
        local sx = x + i * 6
        rect(sx, GROUND_Y - 2, 5, 2, P.hazard2)
        rect(sx + 1, GROUND_Y - 4, 3, 2, P.hazard3)
        rect(sx + 2, GROUND_Y - 6, 1, 2, P.hazard4)
    end
end

local function enemy(P, x, y)
    rect(x - 1, y - 1, 12, 9, P.ink)
    rect(x, y, 10, 7, P.hazard2)
    rect(x, y, 10, 2, P.hazard3)
    rect(x, y + 6, 10, 1, P.hazard1)
    rect(x + 2, y + 3, 1, 1, P.hazard4)
    rect(x + 6, y + 3, 1, 1, P.hazard4)
end

local function window(P, x, y, w, h)
    rect(x, y, w, h, P.ink)
    rect(x + 1, y + 1, w - 2, h - 2, P.frame1)
    rect(x + 1, y + 1, w - 3, h - 3, P.frame3)
    rect(x + 2, y + 2, w - 4, h - 4, P.frame2)
    rect(x + 3, y + 3, w - 6, h - 6, P.panel1)
    local band = floor((h - 6) / 3)
    rect(x + 3, y + 3, w - 6, band, P.panel2)
    rect(x + 3, y + 3 + band, w - 6, 1, P.panel3)
    text("PAUSE", x + 6, y + 2, P.light3)
    text("RESUME", x + 6, y + 13, P.text)
    text("QUIT", x + 6, y + 22, P.dim)
end

local function scene(P)
    local bands = { 0, 20, 38, 52, SCENE_H }
    for i = 1, 4 do
        rect(0, bands[i], config.VW, bands[i + 1] - bands[i], P["sky" .. i])
    end
    layer(P, "far2", "far3", 44, 5, 19, 7)
    layer(P, "mid2", "mid3", 58, 4, 11, 5)
    ground(P)
    player(P, 46, GROUND_Y - 8)
    pickup(P, 80, GROUND_Y - 12)
    pickup(P, 92, GROUND_Y - 16)
    spikes(P, 110, 4)
    enemy(P, 140, GROUND_Y - 7)
    window(P, 152, 6, 56, 34)
end

local function swatches(P)
    rect(0, SCENE_H, config.VW, config.VH - SCENE_H, P.ink)
    text((P.name or "palette"):upper(), 4, SCENE_H + 1, P.text)
    text("TEXT", 120, SCENE_H + 1, P.text)
    text("DIM", 150, SCENE_H + 1, P.dim)
    text("INK", 174, SCENE_H + 1, P.dim)
    rect(193, SCENE_H + 3, 10, 8, P.dim)
    rect(194, SCENE_H + 4, 8, 6, P.ink)
    local half = math.ceil(#roles.ramps / 2)
    for i, r in ipairs(roles.ramps) do
        local col, row = floor((i - 1) / half), (i - 1) % half
        local x, y = 4 + col * 106, SCENE_H + 14 + row * 12
        text(r[1], x, y - 2, P.dim)
        for k = 1, r[2] do
            rect(x + 50 + (k - 1) * 12, y, 10, 8, P[r[1]][k])
        end
    end
end

local function draw(P, begin)
    begin()
    scene(P)
    swatches(P)
    love.graphics.setColor(1, 1, 1, 1)
end

-- Role colours and ramps a built palette lacks (empty when it has all).
function sheet.missing(P)
    local missing = {}
    for _, c in ipairs(roles.colors) do
        if not P[c] then
            missing[#missing + 1] = c
        end
    end
    for _, r in ipairs(roles.ramps) do
        local ramp = P[r[1]]
        if not ramp or #ramp < r[2] then
            missing[#missing + 1] = r[1]
        end
        for i = 1, r[2] do
            if not P[r[1]:lower() .. i] then
                missing[#missing + 1] = r[1]:lower() .. i
            end
        end
    end
    return missing
end

-- Calls save(path) after drawing each sheet into the active canvas.
-- Returns the number of sheets.
function sheet.render(out, begin, save)
    local files = love.filesystem.getDirectoryItems(DIR)
    table.sort(files)
    local n = 0
    for _, file in ipairs(files) do
        local name = file:match("^([%w_]+)%.lua$")
        if name then
            draw(love.filesystem.load(DIR .. "/" .. file)(), begin)
            save(("%s/presets_%s.png"):format(out, name))
            n = n + 1
        end
    end
    return n
end

-- The game's own palette (a custom one from the grill, or a preset the
-- game extended) on the same sheet, as long as it keeps the preset roles.
-- Returns true, or false and the missing roles.
function sheet.renderGame(path, P, begin, save)
    local missing = sheet.missing(P)
    if #missing > 0 then
        return false, "src/game/palette.lua lacks the preset roles: " .. table.concat(missing, ", ")
    end
    draw(P, begin)
    save(path)
    return true
end

return sheet
