-- Lumen colours, draft for phase B (the art pass in phase C refines them):
-- ink black and deep violet/teal for forest and sky, warm gold for every
-- light, one cool accent per creature, dark for everything that hurts.
local Palette = require("src.core.palette")

return Palette.build({
    name = "Lumen",
    colors = {
        ink = "#07060F",
        sky = "#0E0C1F",
        ground = "#1B1A33",
        groundTop = "#2E2B57",
        groundDark = "#121026",
        platform = "#3C3770",
        thorn = "#2A1E3F",
        thornLight = "#4A3566",
        goldDark = "#9A5A12",
        gold = "#F2B33D",
        goldLight = "#FFE7A8",
        foxDark = "#2E7F8C",
        fox = "#6FD3DC",
        foxLight = "#D2F6F5",
        wyrmDark = "#3E5C9A",
        wyrm = "#8FB8FF",
        wyrmLight = "#DCE8FF",
        shadow = "#241A3A",
        shadowEye = "#B04A6A",
        lanternOff = "#4A4566",
        text = "#ECE8F7",
        dim = "#8C85AD",
        frameDark = "#2B2650",
        frame = "#3A3366",
        frameLight = "#4A4280",
        panel = "#1B1733",
        panelBand = "#241F44",
        panelEdge = "#2F2955",
    },
    ramps = {
        GOLD = { "goldDark", "gold", "goldLight" },
        FOX = { "foxDark", "fox", "foxLight" },
        WYRM = { "wyrmDark", "wyrm", "wyrmLight" },
        FRAME = { "frameDark", "frame", "frameLight" },
        PANEL = { "panel", "panelBand", "panelEdge" },
    },
    ui = {
        frame = "FRAME",
        fill = "PANEL",
        text = "text",
        dim = "dim",
        accent = "gold",
        ink = "ink",
    },
})
