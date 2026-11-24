-- The colour roles every palette preset in presets/palettes/ defines, so
-- the skeleton and a game's first milestone work with any of them. A ramp
-- NAME has the colours name1..nameN, dark to light. A game adds its own
-- colours and ramps on top once it owns its palette.
return {
    ramps = {
        { "SKY", 4 }, -- the backdrop, top to horizon
        { "FAR", 3 }, -- distant layer (hills, towers, reef)
        { "MID", 3 }, -- nearer layer (trees, buildings, water)
        { "GROUND", 4 }, -- the play plane: floors, walls, earth
        { "FOLIAGE", 4 }, -- what grows or lies on it: grass, moss, lichen
        { "LIGHT", 4 }, -- warm light: lamps, pickups, score, menu accent
        { "ACCENT", 4 }, -- the player
        { "HAZARD", 4 }, -- what hurts: enemies, spikes
        { "FRAME", 3 }, -- window frame: shadow, mid, light
        { "PANEL", 3 }, -- window fill: fill, top band, band edge
    },
    colors = { "ink", "text", "dim" }, -- outlines and fades; UI text; quiet UI text
    ui = {
        frame = "FRAME",
        fill = "PANEL",
        text = "text",
        dim = "dim",
        accent = "light3",
        ink = "ink",
    },
}
