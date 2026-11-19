-- How far a creature gets across a gap. Simulated with the real physics
-- (src/game/platformer/physics.lua) in free space, so it can never drift
-- from how the game plays: full run speed at takeoff, jump held, the
-- ability used the best way (dash at the apex, glide held all the way).
local config = require("src.config")
local Physics = require("src.game.platformer.physics")

local Reach = {}

local DT = 1 / config.FPS
local MAX_FRAMES = config.FPS * 10

-- dh: landing height above the takeoff in px (negative = lower).
-- useAbility: use the creature's dash or glide.
-- Returns the horizontal distance in px, or 0 when the height is out of
-- reach.
function Reach.gap(P, dh, useAbility)
    local b = Physics.newBody(0, 0, 0, 0)
    b.onGround, b.wasGround, b.vx = true, true, P.run
    local ctl = { x = 1, jumpHeld = true, abilityHeld = useAbility and P.glide ~= nil }
    local minY, apex, dashed = 0, false, false
    for frame = 1, MAX_FRAMES do
        ctl.jump = frame == 1
        ctl.ability = useAbility and P.dash ~= nil and apex and not dashed
        dashed = dashed or ctl.ability
        Physics.step(b, P, ctl, nil, DT)
        minY = math.min(minY, b.y)
        apex = apex or b.vy >= 0
        if apex and b.dashT <= 0 then
            if minY > -dh then
                return 0
            end
            if b.y >= -dh then
                return b.x
            end
        end
    end
    return 0
end

-- The farthest of the plain jump and the ability jump.
function Reach.best(P, dh)
    return math.max(Reach.gap(P, dh, false), Reach.gap(P, dh, true))
end

-- Jump height in px with jump held, from the same simulation.
function Reach.apex(P)
    local b = Physics.newBody(0, 0, 0, 0)
    b.onGround = true
    local ctl = { x = 0, jumpHeld = true }
    local top = 0
    for frame = 1, MAX_FRAMES do
        ctl.jump = frame == 1
        Physics.step(b, P, ctl, nil, DT)
        top = math.min(top, b.y)
        if b.vy > 0 then
            break
        end
    end
    return -top
end

return Reach
