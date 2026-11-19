-- Lumen tunables. Positions and sizes in px at the internal resolution
-- 213x160, speeds in px/s, times in s.
local config = {}

config.T = 8 -- tile size
config.hudH = 12 -- the HUD overlays the top of the level

-- Physics shared by every creature, from the predecessor's tuning. Each
-- creature copies it and overrides what makes it different.
local basePhys = {
    run = 80,
    accelGround = 950,
    accelAir = 650,
    gravity = 650,
    jump = 232,
    maxFall = 230,
    jumpCut = 2.4, -- gravity factor while rising with jump released
    coyote = 0.09, -- jump still allowed this long after leaving a ledge
    buffer = 0.12, -- a jump pressed this early before landing still fires
    landSpeed = 140, -- min fall speed that counts as a landing (sound, dust)
}

local function phys(overrides)
    local p = {}
    for k, v in pairs(basePhys) do
        p[k] = v
    end
    for k, v in pairs(overrides) do
        p[k] = v
    end
    return p
end

-- Creatures differ only in data. An ability is a `dash` or `glide` table in
-- the physics (src/game/platformer/physics.lua reads them).
config.creatures = {
    fox = {
        w = 7, -- fits one-tile tunnels
        h = 7,
        phys = phys({
            run = 96,
            dash = { speed = 240, time = 0.18, cooldown = 0.35 }, -- one per air time
        }),
    },
    wyrm = {
        w = 9,
        h = 12,
        phys = phys({
            run = 68,
            glide = { fall = 40, brake = 1600 }, -- max fall while gliding; braking down to it
        }),
    },
}
config.creatureOrder = { "fox", "wyrm" }

config.hearts = 3

config.hurt = {
    invuln = 1.3,
    respawnInvuln = 1.2,
    knockbackX = 115,
    knockbackY = 160,
}

config.stomp = {
    window = 6, -- px between the feet and an enemy's top that still count as a stomp
    bounce = 185,
}

-- Hit box of a thorn tile, relative to the tile.
config.thorn = { x = 1, y = 3, w = 6, h = 5 }

config.mote = { w = 5, h = 5 }
config.lantern = { w = 6, h = 16 } -- checkpoint
config.greatLantern = { w = 12, h = 24 } -- level goal

config.crawler = { w = 8, h = 6, speed = 22 }
config.shade = {
    w = 9,
    h = 7,
    speed = 26,
    range = 24, -- px each side of its home
    bob = 2, -- px up and down
    bobSpeed = 3, -- rad/s
}

config.camera = {
    lookahead = 16, -- px ahead of the creature in its facing direction
    aheadSpeed = 60, -- px/s the look-ahead shifts after a turn
}

-- Levels must be clearable with this factor of slack over perfect play
-- (perfect takeoff at the very edge, ideal ability timing).
config.levelCheck = { margin = 1.2 }

-- Phase B only (until the title flow arrives): the level and creature a
-- plain `make run` starts in.
config.defaultLevel = "test"
config.defaultCreature = "fox"

return config
