-- Lumen's entity helpers for the level builder (src/game/platformer/
-- level_builder.lua). Coordinates in tiles; `top` is the floor row.
local config = require("src.game.config")

return function(b)
    local T = config.T

    -- Light mote centred in tile (tx, ty).
    function b.mote(tx, ty)
        local c = config.mote
        b.entity(
            "mote",
            tx * T + math.floor((T - c.w) / 2),
            ty * T + math.floor((T - c.h) / 2),
            c.w,
            c.h,
            {
                taken = false,
            }
        )
    end
    -- A row of motes in columns x0..x1, every `step` tiles.
    function b.motes(x0, x1, ty, step)
        for tx = x0, x1, step or 1 do
            b.mote(tx, ty)
        end
    end
    -- Ground walker standing on row `top`, walking left first.
    function b.crawler(tx, top)
        local c = config.crawler
        b.entity("crawler", tx * T, top * T - c.h, c.w, c.h, {
            enemy = true,
            walker = true,
            top = top,
            vx = -c.speed,
            alive = true,
        })
    end
    -- Flying shade patrolling around tile (tx, ty).
    function b.shade(tx, ty)
        local c = config.shade
        b.entity("shade", tx * T, ty * T, c.w, c.h, {
            enemy = true,
            homeX = tx * T,
            homeY = ty * T,
            vx = -c.speed,
            phase = tx,
            alive = true,
        })
    end
end
