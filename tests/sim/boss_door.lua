-- From lantern 3 into the arena: once the fox is inside, the door shuts
-- behind it and the camera locks on the arena; walking back left stops at
-- the door.
local dsl = require("src.core.sim_dsl")

local T = 8
local DOOR = 330 -- the arena door's column
local LOCK_X = 331 * T - 10 -- the inside (24 tiles) centred in the view

return dsl.scenario({
    opts = { level = "grove", checkpoint = 3 },
    frames = 200,
    input = function(t)
        t.hold("right", 0, 69)
        t.hold("left", 70, 199)
    end,
    expect = function(s)
        local ok = s.arena and s.phase == 1 and s.x >= (DOOR + 1) * T and s.camX == LOCK_X
        return ok,
            ("arena %s, phase %s, fox x %d, camera x %d"):format(
                tostring(s.arena),
                tostring(s.phase),
                s.x,
                s.camX
            )
    end,
})
