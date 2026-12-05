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

-- CPU time per frame (step and draw up to the present; the GPU's share
-- shows only in the frame time), measured on the RG35XX SP. The slowest
-- target, the RK3326 (A35 cores, the same Mali-G31 GPU class), is taken as
-- about twice as slow on the CPU, so the SP keeps half the frame budget.
-- An estimate from the core types until a handheld with that chip reports.
config.budget.cpuMsAvg = 6.0
config.budget.cpuMsP95 = 7.0

-- Screens of the target handhelds (docs/forge/milestones/m5.md), for
-- `make shot SCREEN=all`: the canvas is scaled by whole numbers with black
-- borders on each.
config.screens = { "640x480", "720x480", "720x720", "960x544", "480x320" }

-- muOS sleep (src/core/sleep.lua); play mode only.
config.device = {
    sleepMarker = "/run/muos/recent_wake", -- exists from sleep start until ~6 s after the wake
    pollSeconds = 1, -- how often play mode looks for the marker
    wakeGap = 3, -- wall-clock seconds between two frames that count as a suspend
    dozeSleep = 0.1, -- seconds the loop sleeps per frame while dozing
}

-- Ports menu art (`make catalogue`): the game draws its cover into a
-- coverW x coverH canvas, saved at `scale` to the 288x384 box area of
-- muOS's default 640x480 theme.
config.catalogue = { coverW = 144, coverH = 192, scale = 2 }

config.port = {
    porter = "pocket-forge", -- port.json porter until the public identity is set (M5)
    deviceEnv = "POCKET_FORGE_DEVICE", -- set to 1 by the PortMaster launcher
}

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
