-- Stub colours: deep violet field, cool player, warm motes.
local Palette = require("src.core.palette")

return Palette.build({
    name = "Stub",
    colors = {
        bg = "#07060F",
        field = "#141128",
        fieldDot = "#1E1A3A",
        border = "#3A3366",
        wall = "#2B2650",
        wallLight = "#4A4280",
        player = "#6FD3DC",
        playerDark = "#2E7F8C",
        playerLight = "#D2F6F5",
        mote = "#F2B33D",
        moteLight = "#FFF0C2",
        moteDark = "#9A5A12",
        text = "#ECE8F7",
        dim = "#8C85AD",
        panel = "#1B1733",
        panelBand = "#241F44",
        panelEdge = "#2F2955",
    },
    ramps = {
        PLAYER = { "playerDark", "player", "playerLight" },
        MOTE = { "moteDark", "mote", "moteLight" },
        FRAME = { "wall", "border", "wallLight" },
        PANEL = { "panel", "panelBand", "panelEdge" },
    },
    ui = {
        frame = "FRAME",
        fill = "PANEL",
        text = "text",
        dim = "dim",
        accent = "mote",
        ink = "bg",
    },
})
