-- Music loops and ambience beds (formats in src/core/music.lua), in the
-- order they render in the background. `volume` is the loop's level under
-- the master volume.
return {
    {
        name = "theme",
        volume = 0.6,
        song = {
            bpm = 100,
            tracks = {
                {
                    wave = "triangle",
                    volume = 0.3,
                    notes = "C3 - - - . . . . G2 - - - . . . . A2 - - - . . . . F2 - - - . . . .",
                },
                {
                    wave = "sine",
                    volume = 0.15,
                    notes = "C5 . E5 . G5 . E5 . B4 . D5 . G5 . D5 . C5 . E5 . A5 . E5 . A4 . C5 . F5 . C5 .",
                },
            },
        },
    },
}
