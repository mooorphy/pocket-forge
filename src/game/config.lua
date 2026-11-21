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

-- Glowing leaf: a one-way platform moving back and forth on a path.
config.leaf = {
    h = 4, -- px of its box below the top (bounds checks; riders stand on top)
    speed = 30,
    pause = 0.6, -- s at each end
}

-- Crumbling branch: shakes after a landing, falls, regrows.
config.crumble = {
    h = 4,
    shake = 0.4,
    regrow = 3, -- s after it fell
    gravity = 500, -- of the falling piece
    shakeEvery = 3, -- frames per shake offset (visual)
}

-- Falling thorn pod: hangs under a ceiling, wobbles when the creature comes
-- within `trigger` px across (the shadow on the floor below grows), drops,
-- shatters on the floor and grows back.
config.pod = {
    w = 5,
    h = 6,
    trigger = 72, -- a fox running at full speed arrives as it lands
    wobble = 0.4,
    gravity = 700,
    maxFall = 300,
    regrow = 2, -- s after it shattered
    grow = 0.4, -- s it takes to grow back; harmless meanwhile
}

-- The shadow beast (src/game/boss.lua), fought in a level's arena. Phase
-- 1: it prowls towards the creature, crouches, charges to the wall and
-- stands dazed with its core open; a stomp or a dash then is a hit. After
-- a daze it backs off before it prowls again.
config.boss = {
    w = 20,
    h = 20,
    hover = 2, -- px above the floor while it floats; dazed it sits on it
    hitStop = 0.1, -- s the world holds still after a hit
    wake = 1.0, -- s after the door shuts before it moves
    prowl = 30, -- px/s towards the creature
    prowlTime = 1.6, -- s at most before it crouches
    prowlStop = 36, -- px across from the creature where it crouches
    crouch = 0.6, -- s of warning before a charge
    charge = 150, -- px/s
    chargeUp = 20, -- px/s faster per hit
    daze = 1.5, -- s open after hitting the wall
    flinch = 0.5, -- s after a hit, no further hits
    retreat = 1.0, -- s backing off after a daze or a flinch
    retreatSpeed = 40,
    hits = 3, -- per phase
    roar = 2.0, -- s between the phases
    -- Phase 2: hidden in the dark, safe spots shown, eyes glint where it
    -- will come from, a lunge along the pattern's path, then it sits open.
    dark = 0.8, -- s hidden, the safe spots already showing, before the glint
    glint = 1.4,
    lunge = 200, -- px/s
    open = 1.6,
    highLift = 26, -- px between the floor and the beast's bottom in a high sweep
    diveFrom = 110, -- px above the floor a dive starts: the glint shows under the HUD
    down = 2.0, -- s of dissolving after the last hit, then the level is won
    downStop = 0.3, -- s the world holds still on the last hit
    -- The lunges in order (then again): low sweeps along the floor, high
    -- sweeps at ledge height, a dive through the arena's middle. `from`:
    -- the wall it comes from (-1 left, 1 right). `safe`: the arena's spot
    -- groups (b.arena) that the lunge misses; motes mark them.
    patterns = {
        { kind = "low", from = -1, safe = { "ledge", "island" } },
        { kind = "high", from = 1, safe = { "floor", "island" } },
        { kind = "dive", safe = { "ledge", "floor" } },
        { kind = "low", from = 1, safe = { "ledge", "island" } },
        { kind = "high", from = -1, safe = { "floor", "island" } },
        { kind = "dive", safe = { "ledge", "floor" } },
    },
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
    max = 128, -- preallocated particles
    seed = 7, -- the effects' own RNG, never the game's
    spark = { count = 6, speed = 45, life = 0.35, gravity = 0 }, -- mote taken
    puff = { count = 8, speed = 32, life = 0.45, gravity = -25 }, -- enemy defeated
    dust = { count = 3, speed = 22, life = 0.25, gravity = 0 }, -- landing
    shock = { count = 8, speed = 50, life = 0.35, gravity = 60 }, -- the beast hits a wall
    wisp = { count = 16, speed = 70, life = 0.7, gravity = -50 }, -- shadow torn off the beast
}

-- Atmosphere (visual only; src/game/view.lua, art/light.lua,
-- src/game/ambient.lua). The light map is the night's darkness multiplied
-- over the scene with stepped pools lifting it: radius in px and the
-- palette ramp of its bands (outside in).
config.light = {
    pools = {
        lantern = { r = 40, ramp = "LAMP" },
        great = { r = 60, ramp = "LAMP" },
        ember = { r = 18, ramp = "LAMP" }, -- the unlit great lantern
        mote = { r = 12, ramp = "LAMP" },
        firefly = { r = 12, ramp = "GLADE" },
        leaf = { r = 20, ramp = "GLADE" },
        creature = { r = 30, ramp = "COLD" },
        core = { r = 18, ramp = "LAMP" }, -- the dazed beast's open core
        safe = { r = 22, ramp = "LAMP" }, -- a mote marking a safe spot in the dark
        creatureDark = { r = 20, ramp = "COLD" }, -- the creature's light in the dark
    },
    seam = 2, -- px of dither between two bands
}

-- Ambient particles, placed from the frame counter and a fixed seed in a
-- field that wraps around the camera (`margin` px past each screen edge).
config.ambient = {
    seed = 11,
    margin = 24,
    fireflies = { count = 9, wander = 14, speed = 0.012, blink = 150, lit = 70 },
    spores = { count = 14, rise = 5, sway = 3 }, -- px/s up, px sideways
    leaves = { count = 5, fall = 14, drift = 6, sway = 10 },
}

-- The level check (src/game/platformer/level_check.lua): levels must be
-- clearable with horizontal speeds divided by `margin` (slack over perfect
-- play); `hazardBox` is the part of a hazard tile that hurts.
config.levelCheck = { margin = 1.2, hazardBox = config.thorn }

-- Scene flow (src/game/flow.lua), in frames unless noted.
config.flow = {
    fade = 15, -- each half of a dithered fade
    card = 150, -- a level card moves on by itself
    winDelay = 60, -- after the goal, before the win window
    overDelay = 45, -- after the last heart, before the game over window
    toast = 75, -- the mute chip
    titlePan = 12, -- px/s, the title's camera along level 1
    soundMargin = 32, -- px outside the view where world sounds still play
    ambience = "night", -- a level's ambience bed unless its look names one
    musicFadeIn = 0.3, -- s, a loop starting
    musicFadeOut = 0.6, -- s, a loop stopping
    bossFadeOut = 1.0, -- s, the boss song after the last hit
    -- The title's logo reveal: the first letter lights at `start`, then
    -- one every `step` frames, each with sparkles for `sparkle` frames.
    logo = { start = 20, step = 14, sparkle = 16 },
    -- The prologue (prologue.lua): a character every `typeFrames`, a tick
    -- every `tickEvery` characters, the text stands `hold` frames before
    -- the panel moves on. The shadow panel's camera (`lanternX`, px) shows
    -- lantern 1; the beast drifts in at `beastSpeed` px/s and swallows
    -- what it passes. The fox wakes `wakeAt` frames into the ember panel.
    prologue = {
        typeFrames = 2,
        tickEvery = 3,
        hold = 120,
        lanternX = 920,
        emberX = 100, -- px, where the fox sleeps in the ember panel
        beastSpeed = 40,
        wakeAt = 110,
    },
}

-- The level the dev opts (checkpoint, at, boss, ...) start in when they
-- name none.
config.defaultLevel = "edge"
config.defaultCreature = "fox"

return config
