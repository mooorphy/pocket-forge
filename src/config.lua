-- Engine tunables. Pure data: safe to require from src/core and tools.
-- Game tunables live in src/game/config.lua.
local config = {}

config.VW = 213 -- internal resolution, integer 3x on the 640x480 screen
config.VH = 160
config.FPS = 60 -- fixed simulation rate
config.MAX_STEPS = 5 -- max simulation steps per rendered frame

-- Device budgets, measured on the RG35XX SP with a full platformer level
-- (avg ~9 ms, p95 up to ~11 ms, 17-21 draws). p95 14 ms keeps headroom under
-- the 16.7 ms frame. The desktop runs about 4x faster, so a desktop bench
-- near these numbers means the device is far over.
config.budget = {
    frameMsAvg = 12.0,
    frameMsP95 = 14.0,
    drawCallsMax = 40,
}

config.bench = { warmup = 10 } -- frames before measuring starts

config.audio = {
    sampleRate = 22050,
    -- Master volume per level, level 1 is off; handheld speakers are loud.
    levels = { 0, 0.1, 0.2, 0.3, 0.45 },
    defaultLevel = 4,
    renderMsPerFrame = 3, -- background rendering of music loops, per frame
    renderChunk = 1024, -- samples per rendering step inside that budget
}

-- Save slots, written alternately (src/core/save.lua).
config.save = {
    slots = { "save1.txt", "save2.txt" },
}

config.ui = {
    fontSize = 8, -- Silkscreen renders pixel-crisp at multiples of 8
    bigFontSize = 16,
}

config.debug = {
    overlayKey = "f1",
    recordKey = "f5",
}

config.paths = {
    sims = "tests/sim",
    replays = "tests/replays",
}

return config
