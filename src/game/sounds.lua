-- Sound designs for src/core/synth.lua, keyed by the world's event names.
-- Listen to all of them with `make sounds` (WAVs in out/sounds/).
return {
    pickup = {
        wave = "square",
        freq = 660,
        duty = 0.3,
        attack = 0.003,
        sustain = 0.05,
        decay = 0.12,
        volume = 0.45,
        arp = { steps = { 1, 1.5 }, interval = 0.04 },
    },
    dash = {
        wave = "noise",
        freq = 2400,
        slide = -3,
        attack = 0.003,
        sustain = 0.04,
        decay = 0.1,
        volume = 0.4,
        seed = 7,
    },
    won = {
        wave = "triangle",
        freq = 440,
        attack = 0.005,
        sustain = 0.35,
        decay = 0.3,
        volume = 0.6,
        arp = { steps = { 1, 1.25, 1.5, 2 }, interval = 0.09 },
    },
    lost = {
        wave = "saw",
        freq = 330,
        slide = -1.2,
        attack = 0.005,
        sustain = 0.25,
        decay = 0.3,
        volume = 0.35,
    },
}
