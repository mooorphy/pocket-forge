-- Palette preset "meadow" (roles in presets/roles.lua): daylight. A clear
-- blue sky, blue-green hills, fresh greens on warm brown earth, sunny gold
-- pickups, a red player that stands out from the green, purple danger;
-- deep blue windows. Bright and friendly.
-- /new-game copies a preset to src/game/palette.lua; from then on the game
-- owns it and adds its own colours and ramps.
local Palette = require("src.core.palette")

return Palette.build({
    name = "meadow",
    colors = {
        ink = "#1A1426",
        text = "#FFFBF0",
        dim = "#A8B4D0",

        sky1 = "#3E7CC9",
        sky2 = "#62A0E0",
        sky3 = "#8FC3EE",
        sky4 = "#C8E6F8",
        far1 = "#5E9AA8",
        far2 = "#7DB4B0",
        far3 = "#A4CDBE",
        mid1 = "#2F7550",
        mid2 = "#46955E",
        mid3 = "#6FB673",
        ground1 = "#4A2F23",
        ground2 = "#6E4630",
        ground3 = "#9A6A42",
        ground4 = "#C99A5E",
        foliage1 = "#1F5A3A",
        foliage2 = "#2F7F44",
        foliage3 = "#53A84E",
        foliage4 = "#9AD66A",
        light1 = "#B0621E",
        light2 = "#E8962E",
        light3 = "#FFD24A",
        light4 = "#FFF4B8",
        accent1 = "#7A1F3A",
        accent2 = "#C33A55",
        accent3 = "#F0717A",
        accent4 = "#FFC9C2",
        hazard1 = "#2E1A3E",
        hazard2 = "#52296A",
        hazard3 = "#7E3F98",
        hazard4 = "#C08BDB",
        frame1 = "#3A4A7A",
        frame2 = "#4E62A0",
        frame3 = "#6A80C0",
        panel1 = "#1E2440",
        panel2 = "#283058",
        panel3 = "#34406E",
    },
    ramps = {
        SKY = { "sky1", "sky2", "sky3", "sky4" },
        FAR = { "far1", "far2", "far3" },
        MID = { "mid1", "mid2", "mid3" },
        GROUND = { "ground1", "ground2", "ground3", "ground4" },
        FOLIAGE = { "foliage1", "foliage2", "foliage3", "foliage4" },
        LIGHT = { "light1", "light2", "light3", "light4" },
        ACCENT = { "accent1", "accent2", "accent3", "accent4" },
        HAZARD = { "hazard1", "hazard2", "hazard3", "hazard4" },
        FRAME = { "frame1", "frame2", "frame3" },
        PANEL = { "panel1", "panel2", "panel3" },
    },
    ui = {
        frame = "FRAME",
        fill = "PANEL",
        text = "text",
        dim = "dim",
        accent = "light3",
        ink = "ink",
    },
})
