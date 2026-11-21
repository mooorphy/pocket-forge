-- The LUMEN wordmark: hand-drawn letters (rounded, 5 px strokes, 20 px
-- tall) shaded by the sprite kit, gold from a bright top to amber at the
-- bottom, standing on a darker depth layer one pixel right and two down.
-- Every letter also comes unlit (dark iron) for the title's reveal, plus a
-- wide dithered glow behind the word. Pure: colour grids out.
local P = require("src.game.palette")
local D = require("src.core.dither")
local SpriteKit = require("src.core.sprite_kit")
local Grid = require("src.game.art.grid")

local logo = {}

logo.WORD = { "L", "U", "M", "E", "N" }
logo.GAP = 2 -- px between two letter sprites (their outlines touch the gap)
logo.H = 20 -- letter height without outline and depth
logo.DEPTH_X, logo.DEPTH_Y = 1, 2

local GLYPHS = {
    L = {
        ".###..........",
        "#####.........",
        "#####.........",
        "#####.........",
        "#####.........",
        "#####.........",
        "#####.........",
        "#####.........",
        "#####.........",
        "#####.........",
        "#####.........",
        "#####.........",
        "#####.........",
        "#####.........",
        "#####.........",
        "#############.",
        "##############",
        "##############",
        "##############",
        ".############.",
    },
    U = {
        ".###......###.",
        "#####....#####",
        "#####....#####",
        "#####....#####",
        "#####....#####",
        "#####....#####",
        "#####....#####",
        "#####....#####",
        "#####....#####",
        "#####....#####",
        "#####....#####",
        "#####....#####",
        "#####....#####",
        "#####....#####",
        "#####....#####",
        "######..######",
        "##############",
        "##############",
        ".############.",
        "..##########..",
    },
    M = {
        "..########.########..",
        ".#########.#########.",
        "#####################",
        "#####################",
        "#####################",
        "#####...#####...#####",
        "#####...#####...#####",
        "#####...#####...#####",
        "#####...#####...#####",
        "#####...#####...#####",
        "#####...#####...#####",
        "#####...#####...#####",
        "#####...#####...#####",
        "#####...#####...#####",
        "#####...#####...#####",
        "#####...#####...#####",
        "#####...#####...#####",
        "#####...#####...#####",
        "#####...#####...#####",
        ".####...#####...####.",
    },
    E = {
        ".############",
        "#############",
        "#############",
        "#############",
        "#############",
        "#####........",
        "#####........",
        "#####........",
        "###########..",
        "###########..",
        "###########..",
        "###########..",
        "#####........",
        "#####........",
        "#####........",
        "#############",
        "#############",
        "#############",
        "#############",
        ".############",
    },
    N = {
        "..##########..",
        ".############.",
        "##############",
        "##############",
        "##############",
        "#####....#####",
        "#####....#####",
        "#####....#####",
        "#####....#####",
        "#####....#####",
        "#####....#####",
        "#####....#####",
        "#####....#####",
        "#####....#####",
        "#####....#####",
        "#####....#####",
        "#####....#####",
        "#####....#####",
        "#####....#####",
        ".####....####.",
    },
}

logo.GLYPHS = GLYPHS

local LIT = {
    materials = {
        top = { P.light2, P.light3, P.light4, P.lamp3 },
        bottom = { P.light1, P.light2, P.light3, P.light4 },
        depth = P.light1,
    },
    outline = { top = P.light2, bottom = P.light1 },
    ink = P.ink,
}

local UNLIT = {
    materials = {
        top = { P.metal1, P.metal2, P.metal3 },
        bottom = { P.shadow3, P.metal1, P.metal2 },
        depth = P.shadow2,
    },
    ink = P.ink,
}

function logo.name(letter, lit)
    return ("logo_%s_%s"):format(letter, lit and "lit" or "dark")
end

-- Width of a letter's sprite (glyph, outline, depth).
function logo.width(letter)
    return #GLYPHS[letter][1] + 2 + logo.DEPTH_X
end

logo.SPRITE_H = logo.H + 2 + logo.DEPTH_Y

-- The whole word's width with gaps.
function logo.wordWidth()
    local w = 0
    for i, letter in ipairs(logo.WORD) do
        w = w + logo.width(letter) + (i > 1 and logo.GAP or 0)
    end
    return w
end

local function letter(ch, kit)
    local rows = GLYPHS[ch]
    return SpriteKit.render(logo.width(ch), logo.SPRITE_H, kit, function(a)
        for pass = 1, 2 do
            local ox = pass == 1 and 1 + logo.DEPTH_X or 1
            local oy = pass == 1 and 1 + logo.DEPTH_Y or 1
            for y, row in ipairs(rows) do
                for x = 1, #row do
                    if row:sub(x, x) == "#" then
                        local mat = pass == 1 and "depth" or (y <= logo.H / 2 and "top" or "bottom")
                        a.set(ox + x - 1, oy + y - 1, mat)
                    end
                end
            end
        end
    end)
end

logo.GLOW_W, logo.GLOW_H = 150, 56

-- A wide elliptical halo in two light bands with dithered edges, drawn at
-- partial alpha behind the word.
local function halo()
    local w, h = logo.GLOW_W, logo.GLOW_H
    local g = Grid.new(w, h)
    local cx, cy = (w - 1) / 2, (h - 1) / 2
    for y = 0, h - 1 do
        for x = 0, w - 1 do
            local d = math.sqrt(((x - cx) / cx) ^ 2 + ((y - cy) / cy) ^ 2)
            local col = false
            if d < 0.35 or (d < 0.6 and D.on(x, y, (0.6 - d) / 0.25)) then
                col = P.light2
            elseif d < 0.55 or (d < 1 and D.on(x, y, (1 - d) / 0.45)) then
                col = P.light1
            end
            Grid.set(g, x, y, col)
        end
    end
    return g
end

function logo.entries()
    local list = { { name = "logo_glow", grid = halo() } }
    for _, ch in ipairs(logo.WORD) do
        list[#list + 1] = { name = logo.name(ch, true), grid = letter(ch, LIT) }
        list[#list + 1] = { name = logo.name(ch, false), grid = letter(ch, UNLIT) }
    end
    return list
end

return logo
