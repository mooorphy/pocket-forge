-- Palette preset "dusk" (roles in presets/roles.lua): a plum sky glowing
-- rose and orange at the horizon, violet silhouettes, teal water and
-- shadows, warm wood and earth, gold lights, a pale blue player, crimson
-- danger. For evenings: harbours, rooftops, the end of a day.
-- /new-game copies a preset to src/game/palette.lua; from then on the game
-- owns it and adds its own colours and ramps.
local Palette = require("src.core.palette")

return Palette.build({
    name = "dusk",
    colors = {
        ink = "#120A16",
        text = "#FCEBDD",
        dim = "#B48A99",

        sky1 = "#2A1B3D",
        sky2 = "#5A2E52",
        sky3 = "#B04F5E",
        sky4 = "#F08A5D",
        far1 = "#3B2A4A",
        far2 = "#54385C",
        far3 = "#73496A",
        mid1 = "#123440",
        mid2 = "#1C4F5C",
        mid3 = "#2D707A",
        ground1 = "#2B1A1E",
        ground2 = "#4A2A2A",
        ground3 = "#6E4136",
        ground4 = "#9A6447",
        foliage1 = "#1E3B3A",
        foliage2 = "#2E5E52",
        foliage3 = "#4A8A6E",
        foliage4 = "#86C09A",
        light1 = "#8A3A1E",
        light2 = "#D9702E",
        light3 = "#FFB454",
        light4 = "#FFF1C4",
        accent1 = "#2B5C8A",
        accent2 = "#4C8FC4",
        accent3 = "#8CC8EB",
        accent4 = "#E0F4FF",
        hazard1 = "#2A0F26",
        hazard2 = "#5C1A3A",
        hazard3 = "#9A2A4E",
        hazard4 = "#F06A7A",
        frame1 = "#4A2A4A",
        frame2 = "#633A5E",
        frame3 = "#7E4C74",
        panel1 = "#24152A",
        panel2 = "#2F1C36",
        panel3 = "#3B2443",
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
