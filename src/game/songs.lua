-- Lumen's music loops and ambience beds (formats in src/core/music.lua),
-- in the order they render in the background: the night bed first so the
-- title has sound within a second, the prologue's music box, then the
-- forest song, the cave bed and the boss song last (needed minutes
-- later). `volume` is the loop's level
-- under the master volume.

-- One bar of 16 steps per chord: helpers that write the patterns.
local function rep(token, n)
    local t = {}
    for i = 1, n do
        t[i] = token
    end
    return table.concat(t, " ")
end

-- Root for half a bar, the fifth for the other half.
local function bassBar(root, fifth)
    return root .. " " .. rep("-", 6) .. " . " .. fifth .. " " .. rep("-", 6) .. " ."
end

-- Eighth notes up and down a chord: 1 3 5 3 1 3 5 3.
local function arpBar(a, b, c)
    local t = {}
    for _, n in ipairs({ a, b, c, b, a, b, c, b }) do
        t[#t + 1] = n .. " ."
    end
    return table.concat(t, " ")
end

local function join(list)
    return table.concat(list, " ")
end

-- The forest: 88 bpm in D dorian, 16 bars (about 44 s). Chords Dm C G Dm
-- F C G Am, twice; a soft lead with long notes and rests, the second
-- half answering the first.
local FOREST_CHORDS = {
    { "D3", "A2", "D4", "F4", "A4" },
    { "C3", "G2", "C4", "E4", "G4" },
    { "G2", "D3", "G3", "B3", "D4" },
    { "D3", "A2", "D4", "F4", "A4" },
    { "F2", "C3", "F3", "A3", "C4" },
    { "C3", "G2", "C4", "E4", "G4" },
    { "G2", "D3", "G3", "B3", "D4" },
    { "A2", "E3", "A3", "C4", "E4" },
}

local FOREST_LEAD = {
    "A4 - - - . . F4 - G4 - A4 - . . . .",
    "G4 - - - E4 - - - C4 - - - . . . .",
    "D4 - - - G4 - - - B4 - A4 - G4 - . .",
    "A4 - - - - - - - . . . . . . . .",
    "C5 - - - A4 - - - F4 - A4 - C5 - . .",
    "E5 - - - D5 - C5 - G4 - - - . . . .",
    "B4 - - - A4 - G4 - D4 - - - E4 - . .",
    "E4 - - - - - - - . . . . . . . .",
    "D5 - - - C5 - A4 - . . F4 - A4 - . .",
    "G4 - - - - - E4 - G4 - C5 - . . . .",
    "B4 - - - D5 - - - B4 - G4 - A4 - . .",
    "F4 - - - E4 - - - D4 - - - - - . .",
    "A4 - - - C5 - - - F5 - - - E5 - . .",
    "D5 - - - C5 - - - G4 - - - E4 - . .",
    "D4 - - - G4 - - - A4 - B4 - C5 - . .",
    "A4 - - - - - - - - - - - . . . .",
}

local function forest()
    local bass, arp = {}, {}
    for i = 1, 16 do
        local c = FOREST_CHORDS[(i - 1) % 8 + 1]
        bass[i] = bassBar(c[1], c[2])
        arp[i] = arpBar(c[3], c[4], c[5])
    end
    return {
        bpm = 88,
        tracks = {
            { wave = "triangle", volume = 0.24, notes = join(bass) },
            { wave = "triangle", volume = 0.07, notes = join(arp) },
            { wave = "square", volume = 0.06, duty = 0.125, notes = join(FOREST_LEAD) },
        },
        drums = { hat = ". . x . . . x ." },
    }
end

-- The beast: 140 bpm in E phrygian, 8 bars (about 14 s). A driving saw
-- bass in eighths, stabs on the off-beats, a lead that keeps falling back
-- onto E and F.
local BOSS_BASS = {
    "E2 . E2 . E3 . E2 . F2 . E2 . G2 . E2 .",
    "E2 . E2 . E3 . E2 . F2 . E2 . D2 . E2 .",
    "E2 . E2 . E3 . E2 . F2 . E2 . G2 . E2 .",
    "E2 . E2 . E3 . E2 . F2 . G2 . A2 . B2 .",
    "C2 . C2 . C3 . C2 . D2 . C2 . E2 . C2 .",
    "C2 . C2 . C3 . C2 . D2 . C2 . E2 . C2 .",
    "D2 . D2 . D3 . D2 . E2 . D2 . F2 . D2 .",
    "F2 . F2 . F3 . F2 . E2 . E2 . F2 . E2 .",
}

local BOSS_LEAD = {
    "E5 - - - F5 - - - E5 - D5 - C5 - B4 -",
    "C5 - - - - - - - B4 - - - - - - -",
    "E5 - - - G5 - - - F5 - E5 - D5 - C5 -",
    "B4 - - - - - - - . . . . . . . .",
    "C5 - - - E5 - - - G5 - - - F5 - E5 -",
    "D5 - - - - - - - C5 - - - - - - -",
    "D5 - - - F5 - - - A5 - G5 - F5 - E5 -",
    "F5 - - - - - - - E5 - - - - - - -",
}

-- The prologue: a music box at 76 bpm in A minor, 8 bars (about 25 s).
-- Am F C G Am F C Am; a high bell melody over a soft arpeggio and long
-- bass notes, no drums.
local TALE_CHORDS = {
    { "A2", "A3", "C4", "E4" },
    { "F2", "F3", "A3", "C4" },
    { "C3", "C4", "E4", "G4" },
    { "G2", "G3", "B3", "D4" },
    { "A2", "A3", "C4", "E4" },
    { "F2", "F3", "A3", "C4" },
    { "C3", "C4", "E4", "G4" },
    { "A2", "A3", "C4", "E4" },
}

local TALE_BELL = {
    "E5 - - - C5 - - - A4 - - - C5 - - -",
    "F5 - - - E5 - - - C5 - - - A4 - - -",
    "G4 - - - C5 - - - E5 - - - G5 - - -",
    "D5 - - - - - - - B4 - - - - - - -",
    "E5 - - - A5 - - - G5 - - - E5 - - -",
    "F5 - - - E5 - - - D5 - - - C5 - - -",
    "E5 - - - D5 - - - C5 - - - G4 - - -",
    "A4 - - - - - - - - - - - . . . .",
}

local function tale()
    local bass, arp = {}, {}
    for i, c in ipairs(TALE_CHORDS) do
        bass[i] = c[1] .. " " .. rep("-", 14) .. " ."
        arp[i] = arpBar(c[2], c[3], c[4])
    end
    return {
        bpm = 76,
        gate = 0.95,
        tracks = {
            { wave = "triangle", volume = 0.2, notes = join(bass) },
            { wave = "sine", volume = 0.09, notes = join(arp) },
            { wave = "triangle", volume = 0.14, notes = join(TALE_BELL) },
        },
    }
end

local function boss()
    return {
        bpm = 140,
        tracks = {
            { wave = "saw", volume = 0.12, notes = join(BOSS_BASS) },
            {
                wave = "square",
                volume = 0.05,
                duty = 0.5,
                notes = "E4 . . B4 . . E4 . . . . . F4 - . .",
            },
            { wave = "square", volume = 0.07, duty = 0.25, notes = join(BOSS_LEAD) },
        },
        drums = {
            kick = "x . . . . . . . x . . x . . . .",
            snare = ". . . . x . . . . . . . x . . .",
            hat = "x . x . x . x . x . x . x . x .",
        },
    }
end

return {
    {
        name = "night",
        volume = 0.4,
        ambience = {
            seconds = 12,
            seed = 3,
            noise = { volume = 1.2, swells = 2, depth = 0.5 },
            chirps = {
                count = 10,
                freq = 4300,
                pulses = 3,
                pulse = 0.016,
                gap = 0.028,
                volume = 0.035,
            },
        },
    },
    { name = "tale", volume = 0.8, song = tale() },
    { name = "forest", volume = 0.8, song = forest() },
    {
        name = "cave",
        volume = 0.45,
        ambience = {
            seconds = 10,
            seed = 5,
            noise = { volume = 1.6, swells = 1, depth = 0.3 },
            chirps = {
                count = 5,
                freq = 1600,
                pulses = 1,
                pulse = 0.035,
                gap = 0.05,
                volume = 0.05,
            },
        },
    },
    { name = "boss", volume = 0.8, song = boss() },
}
