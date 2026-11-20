-- Level 3's arena as the boss bots see it (tiles; layout in
-- src/game/levels/grove.lua).
return {
    floor = 54,
    x0 = 331,
    x1 = 354,
    ledges = {
        { x0 = 333, x1 = 337, top = 50, from = 331, dir = 1 },
        { x0 = 348, x1 = 352, top = 50, from = 354, dir = -1 },
    },
    island = { x0 = 340, x1 = 345, top = 46 },
}
