-- Palette preset "ember" (roles in presets/roles.lua): near-black reds
-- and browns, a plum haze of smoke in the distance, smouldering rock, ochre
-- lichen, glowing orange fire for every light, a cool teal player against
-- the heat, crimson danger. For caves, dungeons, forges and volcanoes.
-- /new-game copies a preset to src/game/palette.lua; from then on the game
-- owns it and adds its own colours and ramps.
local Palette = require("src.core.palette")

return Palette.build({
    name = "ember",
    colors = {
        ink = "#0C0706",
        text = "#FBE8D6",
        dim = "#A88270",

        sky1 = "#140A0A",
        sky2 = "#22100E",
        sky3 = "#341714",
        sky4 = "#4A1F18",
        far1 = "#2C1A22",
        far2 = "#3E2430",
        far3 = "#563040",
        mid1 = "#1E0F0D",
        mid2 = "#301712",
        mid3 = "#5A2A1A",
        ground1 = "#1F1410",
        ground2 = "#33221A",
        ground3 = "#4D3326",
        ground4 = "#6E4A36",
        foliage1 = "#3A2A1A",
        foliage2 = "#5C4426",
        foliage3 = "#8A6A34",
        foliage4 = "#B89A5A",
        light1 = "#8A2A0C",
        light2 = "#E0561A",
        light3 = "#FFA33A",
        light4 = "#FFE7A0",
        accent1 = "#1F4D5A",
        accent2 = "#2E7A86",
        accent3 = "#5CB8B8",
        accent4 = "#B8F0E6",
        hazard1 = "#2A0A14",
        hazard2 = "#5A0F22",
        hazard3 = "#9A1A30",
        hazard4 = "#E8485A",
        frame1 = "#4A2418",
        frame2 = "#663222",
        frame3 = "#86432C",
        panel1 = "#1C100C",
        panel2 = "#261712",
        panel3 = "#331F18",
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
