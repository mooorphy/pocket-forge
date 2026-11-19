-- Shadow creatures in the fox's chibi style but dark: near-black bodies, a
-- violet rim on top, glowing magenta eyes. Everything that hurts is dark.
-- Sprites face right; the view mirrors them. Pure: colour grids out.
local P = require("src.game.palette")
local Pose = require("src.game.art.pose")

local enemies = {}

local LETTERS = {
    K = "body",
    k = "under",
    R = "rim",
    r = "legs",
    E = "eye",
}

local kit = {
    materials = {
        body = P.shadow2,
        under = P.shadow1,
        rim = P.hazard3,
        legs = P.hazard2,
        eye = P.eye,
    },
    ink = P.ink,
}

local function mirror(rows)
    local out = {}
    for i, row in ipairs(rows) do
        out[i] = row:reverse()
    end
    return out
end

-- Crawler: a spiky shadow beetle on little legs.
local CRAWLER = {
    w = 12,
    h = 9,
    origin = { 1, 1 },
    feet = { x = 5, y = 7 },
    parts = {
        body = {
            "..R.R.R...",
            ".RKKKKKR..",
            "RKKKKKKKR.",
            "KKKKKKEKEK",
            "KKKKKKKKKK",
            "kkkkkkkkkk",
        },
        legsA = { ".r.r..r.r." },
        legsB = { "r.r..r.r.." },
    },
    frames = {
        walk = {
            { { "body", 0, 0 }, { "legsA", 0, 6 } },
            { { "body", 0, 0 }, { "legsB", 0, 6 } },
        },
    },
}

local wingUp = { "R...", "KR..", "KKR.", ".KKK" }
local wingMid = { "....", "RR..", "KKKK", "...." }
local wingDown = { "....", "...K", ".KKR", "KR.." }

-- Flutter-shade: a round shadow puff on bat wings.
local SHADE = {
    w = 17,
    h = 10,
    origin = { 1, 1 },
    feet = { x = 8, y = 8 },
    parts = {
        body = {
            ".RRRRR.",
            "RKKKKKR",
            "KKKEKEK",
            "KKKKKKK",
            "kKKKKKk",
            ".kkkkk.",
        },
        upL = wingUp,
        upR = mirror(wingUp),
        midL = wingMid,
        midR = mirror(wingMid),
        downL = wingDown,
        downR = mirror(wingDown),
    },
    frames = {
        fly = {
            { { "upL", 0, 0 }, { "upR", 11, 0 }, { "body", 4, 2 } },
            { { "midL", 0, 2 }, { "midR", 11, 2 }, { "body", 4, 2 } },
            { { "downL", 0, 3 }, { "downR", 11, 3 }, { "body", 4, 2 } },
        },
    },
}

enemies.DEFS = { crawler = CRAWLER, shade = SHADE }
-- The animation each kind plays.
enemies.ANIM = { crawler = "walk", shade = "fly" }

function enemies.name(kind, frame)
    return ("%s_%s_%d"):format(kind, enemies.ANIM[kind], frame)
end

function enemies.count(kind)
    return #enemies.DEFS[kind].frames[enemies.ANIM[kind]]
end

-- The pixel that sits on the hitbox's bottom centre.
function enemies.feet(kind)
    return enemies.DEFS[kind].feet
end

function enemies.entries()
    local list = {}
    for _, kind in ipairs({ "crawler", "shade" }) do
        local def = enemies.DEFS[kind]
        for i, pose in ipairs(def.frames[enemies.ANIM[kind]]) do
            list[#list + 1] =
                { name = enemies.name(kind, i), grid = Pose.render(def, pose, kit, LETTERS) }
        end
    end
    return list
end

return enemies
