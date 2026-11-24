-- Sound designs for src/core/synth.lua, one preset per sound the world asks
-- for. Listen with `make sounds` (WAVs in out/sounds/).
return {
    presets = {
        start = {
            wave = "square",
            freq = 660,
            duty = 0.25,
            attack = 0.001,
            sustain = 0.06,
            decay = 0.06,
            volume = 0.25,
            arp = { steps = { 1, 1.5 }, interval = 0.04 },
        },
    },
    silent = {},
}
