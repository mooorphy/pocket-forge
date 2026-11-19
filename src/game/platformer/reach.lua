-- Where a creature gets with one move, simulated with the real physics
-- (src/game/platformer/physics.lua) against a level's tiles, so walls,
-- ceilings and one-way platforms count and the result can never drift
-- from how the game plays.
local config = require("src.config")
local Physics = require("src.game.platformer.physics")

local Reach = {}

local DT = 1 / config.FPS
local MAX_FRAMES = config.FPS * 4
local MAX_GROUND = 20 -- frames a walk-off may stay on the ground

-- A move from standing:
--   dir   -1, 0 or 1: the direction held all the way
--   jump  jump on the first frame, held to the full height
--   run   full run speed at takeoff (a run-up); otherwise from standing
--   dash  nil, "apex" or a frame number: when the dash is pressed
--   turn  nil or a frame count: the held direction flips every `turn`
--         frames (steering back and forth on the way down)
--   stop  nil or a frame number: the direction is released from then on
-- P: the physics table; w, h: the body; x, feet: its start (left edge,
-- feet row in px). visit(b) runs after every frame; returning false ends
-- the move without a landing (a hazard).
-- Returns the landed body, or nil (fell out of the level, a hazard, no
-- takeoff, or still in the air after MAX_FRAMES).
function Reach.fly(L, P, w, h, x, feet, move, visit)
    local b = Physics.newBody(x, feet - h, w, h)
    b.onGround, b.wasGround = true, true
    b.vx = move.run and move.dir * P.run or 0
    if move.dir ~= 0 then
        b.facing = move.dir
    end
    local ctl = { x = move.dir, jumpHeld = move.jump or false }
    local bottom = L.H * L.T
    local air, ground, dashed = false, 0, false
    for frame = 1, MAX_FRAMES do
        ctl.jump = move.jump and frame == 1
        if move.turn and frame % move.turn == 0 then
            ctl.x = -ctl.x
        end
        if frame == move.stop then
            ctl.x = 0
        end
        local dash = move.dash
        ctl.ability = not dashed
            and dash ~= nil
            and ((dash == "apex" and air and b.vy >= 0) or frame == dash)
        dashed = dashed or ctl.ability
        Physics.step(b, P, ctl, L, DT)
        if visit and visit(b) == false then
            return nil
        end
        if b.y > bottom then
            return nil
        end
        if b.onGround then
            if air then
                return b
            end
            ground = ground + 1
            if ground > MAX_GROUND then
                return nil
            end
        else
            air = true
        end
    end
    return nil
end

-- Jump height in px with jump held, in free space.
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
