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

-- Creatures are data; Lumen has one, the wisp-fox. Moves are tables in the
-- physics (src/game/platformer/physics.lua reads them). The list form keeps
-- the level check and the world general.
config.creatures = {
    fox = {
        w = 7, -- fits one-tile tunnels
        h = 7,
        phys = phys({
            run = 96,
            dash = { speed = 240, time = 0.18, cooldown = 0.35 }, -- one per air time
            crouch = { h = 4, speed = 32 }, -- low shades pass over; crawl speed
        }),
    },
}
config.creatureOrder = { "fox" }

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
    -- A low shade's home is this many px above the floor: it hits a
    -- standing fox (7 px) but passes over a ducking one (4 px).
    skim = 14,
}

-- Vertical values are screen rows of the creature's feet (the view is 160
-- px high, the HUD covers the top 12).
config.camera = {
    lookahead = 16, -- px ahead of the creature in its facing direction
    aheadSpeed = 60, -- px/s the look-ahead shifts after a turn
    rest = 100, -- feet row the camera settles to on the ground
    deadTop = 52, -- in the air the feet move between these rows freely
    deadBottom = 120,
    settleSpeed = 110, -- px/s towards the rest row after landing
    lookDown = {
        minFall = 150, -- px/s of falling that counts as a drop
        delay = 0.12, -- s of such falling before the camera looks down
        max = 44, -- px it looks ahead downwards
        speed = 100, -- px/s it shifts in and back out
    },
}

-- Creature animation (visual only; src/game/anim.lua). Times in frames
-- at 60 Hz unless noted.
config.anim = {
    breath = 24, -- idle: frames per breathing pose
    blinkEvery = 170, -- idle: a blink starts every this many frames
    blinkLength = 7,
    runStride = 6, -- px run per run frame, so the feet match the speed
    runMinSpeed = 12, -- px/s; slower counts as standing
    apexSpeed = 70, -- px/s; |vy| below this in the air shows the apex frame
    land = 6, -- frames of the landing squash
    hurt = 20, -- frames of the wince after a hit
    squat = 4, -- frames of the half-squat when ducking starts
    ceilingProbe = 6, -- px above the hitbox that must be free, or the fox crawls
    crawlerStep = 8, -- frames per crawler walk frame
    shadeFlap = 6, -- frames per flutter-shade wing frame
    ghosts = { 3, 6 }, -- dash afterimages: positions this many frames ago
    ghostAlpha = { 0.45, 0.2 },
}

-- Event particles (visual only; src/game/fx.lua). Speeds in px/s, life in
-- s; gravity pulls down (negative floats up).
config.fx = {
    max = 48, -- preallocated particles
    seed = 7, -- the effects' own RNG, never the game's
    spark = { count = 6, speed = 45, life = 0.35, gravity = 0 }, -- mote taken
    puff = { count = 8, speed = 32, life = 0.45, gravity = -25 }, -- enemy defeated
    dust = { count = 3, speed = 22, life = 0.25, gravity = 0 }, -- landing
}

-- The level check (src/game/platformer/level_check.lua): levels must be
-- clearable with horizontal speeds divided by `margin` (slack over perfect
-- play); `hazardBox` is the part of a hazard tile that hurts.
config.levelCheck = { margin = 1.2, hazardBox = config.thorn }

-- Until the title flow arrives (phase E): the level and creature a plain
-- `make run` starts in.
config.defaultLevel = "edge"
config.defaultCreature = "fox"

return config
