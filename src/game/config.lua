-- Stub game tunables. Positions in px at the internal resolution 213x160.
local config = {}

config.hudH = 12

-- Play area below the HUD.
config.field = { x = 4, y = 14, w = 205, h = 142 }

-- Solid pillars inside the field.
config.walls = {
    { x = 100, y = 40, w = 8, h = 60 },
}

config.player = {
    size = 7,
    start = { x = 30, y = 70 },
    speed = 60, -- px/s
    dashSpeed = 170,
    dashTime = 0.15, -- s
    dashCooldown = 0.5,
}

config.motes = {
    count = 3,
    size = 5,
    margin = 10, -- min distance from the field edge and walls
}

config.timeLimit = 20 -- s until the run is lost

return config
