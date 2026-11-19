-- The wisp-fox as a cute chibi monster, hand-pixelled in parts (heads,
-- bodies, feet). Every frame is a pose: a list of parts with offsets, drawn
-- in order. Letters are flat palette tones; the sprite kit adds the ink
-- outline. Sprites face right; the view mirrors them. All frames of a
-- creature share one canvas and one feet anchor. Pure: colour grids out.
local P = require("src.game.palette")
local Pose = require("src.game.art.pose")

local creatures = {}

-- Letter -> material. "e" is the upper eye pixel, which a blink closes.
local LETTERS = {
    W = "white",
    L = "light",
    M = "mid",
    D = "dark",
    E = "eye",
    e = "eye",
    P = "blush",
}

local kit = {
    materials = {
        white = P.accent4,
        light = P.accent3,
        mid = P.accent2,
        dark = P.accent1,
        eye = P.ink,
        blush = P.blush,
    },
    ink = P.ink,
}

-- Wisp-fox: round head with pointed ears on a tiny body. Ducks and crawls
-- flat, the same pose it takes under a low ceiling.
local FOX = {
    w = 16,
    h = 16,
    origin = { 1, 1 }, -- added to every part offset, room for the outline
    feet = { x = 6, y = 13 }, -- canvas pixel that stands on the hitbox's bottom centre
    parts = {
        head = {
            ".W....W...",
            ".WL...WL..",
            ".WWWWWWWL.",
            "WWWWWWWWWL",
            "WWWWeWWeWL",
            "WWWWEWWEWL",
            "LWWPWWWWPL",
            ".LLWWWWWL.",
        },
        -- Ears flat back, eyes narrowed.
        headDash = {
            "..........",
            "WWL..WWL..",
            ".WWWWWWWL.",
            "WWWWWWWWWL",
            "WWWWWWWWWL",
            "WWWWEEWEEL",
            "LWWPWWWWPL",
            ".LLWWWWWL.",
        },
        -- Wince: squeezed eyes, open mouth.
        headHurt = {
            ".W....W...",
            ".WL...WL..",
            ".WWWWWWWL.",
            "WWWEWWWEWL",
            "WWWWEWEWWL",
            "WWWEWWWEWL",
            "LWWPWEWWPL",
            ".LLWWWWWL.",
        },
        body = {
            "LLLLLLLM",
            "MLLLLLMM",
            ".MLLLLM.",
        },
        bodyDash = {
            "LLLLLLLLLM",
            "MMLLLLLLMM",
            "..MMLLLMM.",
        },
        stand = { ".DD..DD." },
        stepA = { "DD...DD." },
        stepB = { ".DD...DD" },
        passing = { "..DDDD.." },
        spread = { "DD....DD" },
        tuck = { "..DD.DD." },
        kick = { ".M...M..", "D...D..." },
        dangle = { ".M....M.", ".D....D." },
        trail = { "DD.DD..." },
        -- Flat: ducking, crawling, and under low ceilings. The ears lie flat
        -- back, like in the dash.
        low1 = {
            "WWL..WWL..",
            ".WWWWWWWL.",
            "WWWWeWWeWL",
            "WWWWEWWEWL",
            "LWWPWWWWPL",
            "LLLLLLLLLM",
            ".MLLLLLLM.",
            ".DD...DD..",
        },
        low2 = {
            "WWL..WWL..",
            ".WWWWWWWL.",
            "WWWWeWWeWL",
            "WWWWEWWEWL",
            "LWWPWWWWPL",
            "LLLLLLLLLM",
            ".MLLLLLLM.",
            "...DD..DD.",
        },
    },
    frames = {
        idle = {
            { { "body", 2, 9 }, { "stand", 2, 12 }, { "head", 1, 1 } },
            { { "body", 2, 9 }, { "stand", 2, 12 }, { "head", 1, 2 } },
            { { "body", 2, 9 }, { "stand", 2, 12 }, { "head", 1, 1 }, blink = true },
            { { "body", 2, 9 }, { "stand", 2, 12 }, { "head", 1, 2 }, blink = true },
        },
        run = {
            { { "body", 2, 9 }, { "stepA", 2, 12 }, { "head", 2, 1 } },
            { { "body", 2, 8 }, { "passing", 2, 11 }, { "head", 2, 0 } },
            { { "body", 2, 9 }, { "stepB", 2, 12 }, { "head", 2, 1 } },
            { { "body", 2, 8 }, { "passing", 2, 11 }, { "head", 2, 0 } },
        },
        jump = { { { "body", 2, 8 }, { "kick", 2, 11 }, { "head", 2, 0 } } },
        apex = { { { "body", 2, 9 }, { "tuck", 2, 12 }, { "head", 1, 1 } } },
        fall = { { { "body", 2, 9 }, { "dangle", 2, 12 }, { "head", 1, 1 } } },
        land = { { { "body", 2, 9 }, { "spread", 2, 12 }, { "head", 1, 2 } } },
        dash = { { { "bodyDash", 1, 9 }, { "trail", 0, 12 }, { "headDash", 4, 2 } } },
        hurt = { { { "body", 1, 9 }, { "spread", 1, 12 }, { "headHurt", 0, 1 } } },
        -- Half-squat on the way down, then low (with a blink).
        crouch = {
            { { "body", 2, 9 }, { "spread", 2, 12 }, { "head", 1, 3 } },
            { { "low1", 1, 5 } },
            { { "low1", 1, 5 }, blink = true },
        },
        crawl = { { { "low1", 1, 5 } }, { { "low2", 1, 5 } } },
    },
}

creatures.DEFS = { fox = FOX }

-- Animation names in a stable order (atlas and sheet).
creatures.ANIMS =
    { "idle", "run", "jump", "apex", "fall", "land", "dash", "hurt", "crouch", "crawl" }

function creatures.name(id, anim, frame)
    return ("%s_%s_%d"):format(id, anim, frame)
end

-- Number of frames of an animation, 0 when the creature has none.
function creatures.count(id, anim)
    local frames = creatures.DEFS[id].frames[anim]
    return frames and #frames or 0
end

-- Where the sprite's feet pixel sits, for anchoring it on the hitbox.
function creatures.feet(id)
    return creatures.DEFS[id].feet
end

function creatures.entries()
    local list = {}
    for id, def in pairs(creatures.DEFS) do
        for _, anim in ipairs(creatures.ANIMS) do
            for i, pose in ipairs(def.frames[anim] or {}) do
                list[#list + 1] = {
                    name = creatures.name(id, anim, i),
                    grid = Pose.render(def, pose, kit, LETTERS),
                }
            end
        end
    end
    return list
end

return creatures
