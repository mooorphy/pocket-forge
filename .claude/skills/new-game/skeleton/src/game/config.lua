-- Every game tunable lives here; logic never holds magic numbers.
return {
    player = {
        size = 8, -- px
        speed = 60, -- px/s
        startX = 102,
        startY = 76,
        top = 14, -- px kept free for the hint line
    },
    title = {
        logoY = 50,
        pressY = 100,
        blink = 30, -- frames on, frames off
    },
    hud = { x = 4, y = 4 },
}
