-- Lumen colours, named by role so the preset fits any game (M4 ships it).
-- Night forest: ink and deep violet sky, violet and teal tree layers that
-- stay in low values, the play plane (moss, soil, branches) carries the
-- contrast. Every light source is in LIGHT, the creatures share ACCENT,
-- everything that hurts is dark (SHADOW, HAZARD). Ramps run dark to light.
local Palette = require("src.core.palette")

return Palette.build({
    name = "Lumen",
    colors = {
        ink = "#07060F",

        sky1 = "#0A0918",
        sky2 = "#100D24",
        sky3 = "#171332",
        sky4 = "#211A42",
        star = "#9C95C4",
        starBright = "#E4E0F5",

        far1 = "#1A1636",
        far2 = "#251F48",
        far3 = "#352C5E",

        mid1 = "#0E1A26",
        mid2 = "#142735",
        mid3 = "#1F3846",

        near1 = "#0A0D18",
        near2 = "#111727",
        near3 = "#1A2236",

        -- Caves: the back wall and far stalagmites (CAVE), the root cords
        -- (ROOT); the near layer shares NEAR.
        cave1 = "#08070E",
        cave2 = "#0D0B16",
        cave3 = "#141020",
        cave4 = "#1E182E",
        root1 = "#150F1C",
        root2 = "#201729",
        root3 = "#2E2139",

        soil1 = "#130E1B",
        soil2 = "#1E1529",
        soil3 = "#2B1F37",
        soil4 = "#3D2C48",

        moss1 = "#183A3A",
        moss2 = "#22594F",
        moss3 = "#3A8468",
        moss4 = "#7CC28E",

        bark1 = "#24161A",
        bark2 = "#3B2626",
        bark3 = "#5A3D36",
        bark4 = "#80604E",

        hazard1 = "#1B0F2B",
        hazard2 = "#34204F",
        hazard3 = "#553878",
        hazard4 = "#B49BD8",

        light1 = "#6E3A0E",
        light2 = "#B8691A",
        light3 = "#F2B33D",
        light4 = "#FFE9AE",

        accent1 = "#24607A",
        accent2 = "#47AECB",
        accent3 = "#97E3F0",
        accent4 = "#E6FCFF",
        blush = "#E68FB4",

        shadow1 = "#040308",
        shadow2 = "#130D20",
        shadow3 = "#2E2149",
        eye = "#E8457E",

        metal1 = "#1C1A2B",
        metal2 = "#34304B",
        metal3 = "#565073",

        frame1 = "#2B2650",
        frame2 = "#3A3366",
        frame3 = "#4A4280",
        panel1 = "#1B1733",
        panel2 = "#241F44",
        panel3 = "#2F2955",
        text = "#ECE8F7",
        dim = "#8C85AD",
        -- Light map, multiplied over the scene (white leaves it as it is):
        -- the night's darkness, then pools that lift it. Every channel of
        -- a pool stays at or above `night`, so pools only ever brighten.
        night = "#736E9E",
        nightCave = "#625D8C", -- darker underground, so every light counts
        -- The beast swallows the light: the night steps down to the abyss.
        dark1 = "#56527E",
        dark2 = "#3C395C",
        dark3 = "#25233B",
        abyss = "#141224",
        lamp1 = "#A898AE",
        lamp2 = "#DCC6C4",
        lamp3 = "#FFF4E6",
        cold1 = "#8C9AC4",
        cold2 = "#B4C8EE",
        cold3 = "#F2F6FF", -- the creature itself stays at full brightness
        glade1 = "#86A6A6",
        glade2 = "#B4DCCB",
    },
    ramps = {
        SKY = { "sky1", "sky2", "sky3", "sky4" },
        FAR = { "far1", "far2", "far3" },
        MID = { "mid1", "mid2", "mid3" },
        NEAR = { "near1", "near2", "near3" },
        CAVE = { "cave1", "cave2", "cave3", "cave4" },
        ROOT = { "root1", "root2", "root3" },
        SOIL = { "soil1", "soil2", "soil3", "soil4" },
        MOSS = { "moss1", "moss2", "moss3", "moss4" },
        BARK = { "bark1", "bark2", "bark3", "bark4" },
        HAZARD = { "hazard1", "hazard2", "hazard3", "hazard4" },
        LIGHT = { "light1", "light2", "light3", "light4" },
        ACCENT = { "accent1", "accent2", "accent3", "accent4" },
        SHADOW = { "shadow1", "shadow2", "shadow3" },
        METAL = { "metal1", "metal2", "metal3" },
        FRAME = { "frame1", "frame2", "frame3" },
        PANEL = { "panel1", "panel2", "panel3" },
        LAMP = { "lamp1", "lamp2", "lamp3" }, -- warm pools: lanterns, motes
        COLD = { "cold1", "cold2", "cold3" }, -- the creature's pool
        GLADE = { "glade1", "glade2" }, -- fireflies, glowing leaves
        DARK = { "dark1", "dark2", "dark3", "abyss" }, -- the night swallowed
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
