-- Lumen's entity helpers for the level builder (src/game/platformer/
-- level_builder.lua). Coordinates in tiles; `top` is the floor row.
local config = require("src.game.config")

return function(b, L)
    local T = config.T

    -- The boss arena: inside columns x0..x1 over floor row `top`, entered
    -- through the door in column `door` (the three rows above the floor).
    -- The world shuts the door once the creature is fully inside. spots:
    -- groups of { tx, row } floors (ledge, island, floor) that the beast's
    -- lunges name as safe (config.boss.patterns).
    function b.arena(x0, x1, top, door, spots)
        L.arena = { x0 = x0, x1 = x1, top = top, door = door, doorRows = 3, spots = spots }
    end

    -- A giant trunk: solid ground in columns x0..x1 from row `top` down to
    -- row `bottom`, drawn as bark below its grassy top (L.trunks).
    function b.trunk(x0, x1, top, bottom)
        b.block(x0, x1, top, bottom)
        L.trunks = L.trunks or {}
        L.trunks[#L.trunks + 1] = { x0 = x0, x1 = x1, top = top, bottom = bottom }
    end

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
                collect = true,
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
    local function shade(tx, y)
        local c = config.shade
        b.entity("shade", tx * T, y, c.w, c.h, {
            enemy = true,
            homeX = tx * T,
            homeY = y,
            vx = -c.speed,
            phase = tx,
            alive = true,
        })
    end
    -- Flying shade patrolling around tile (tx, ty).
    function b.shade(tx, ty)
        shade(tx, ty * T)
    end
    -- Shade skimming over the floor on row `top`, low enough that only
    -- ducking gets under it.
    function b.lowShade(tx, top)
        shade(tx, top * T - config.shade.skim)
    end
    -- Glowing leaf, w tiles wide, its top moving between rows/columns
    -- (x0, top0) and (x1, top1) and back; phase in s shifts it along.
    function b.leaf(x0, top0, x1, top1, w, phase)
        local c = config.leaf
        b.entity("leaf", x0 * T, top0 * T, w * T, c.h, {
            platform = "mover",
            x0 = x0 * T,
            y0 = top0 * T,
            x1 = x1 * T,
            y1 = top1 * T,
            speed = c.speed,
            pause = c.pause,
            phase = phase or 0,
        })
    end
    -- Crumbling branch over columns x0..x1, its top on row `top`.
    function b.crumble(x0, x1, top)
        b.entity("crumble", x0 * T, top * T, (x1 - x0 + 1) * T, config.crumble.h, {
            platform = "crumbler",
        })
    end
    -- Thorn pod in tile (tx, ty), hanging from the tile above; it falls
    -- onto the first floor below (found when the world starts).
    function b.pod(tx, ty)
        local c = config.pod
        b.entity("pod", tx * T + math.floor((T - c.w) / 2), ty * T, c.w, c.h, {
            pod = true,
            homeY = ty * T,
        })
    end
end
