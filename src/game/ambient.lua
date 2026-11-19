-- Ambient particles (visual only, never read by gameplay): fireflies that
-- wander and blink, spores rising, leaves falling. Their parameters come
-- from a fixed seed; positions are a pure function of the frame and the
-- camera, in a field one margin wider than the screen on every side that
-- wraps around the camera. So they hold still in the world while it
-- scrolls, nothing is allocated per frame, and shots reproduce.
local engineConfig = require("src.config")
local config = require("src.game.config")
local rng = require("src.core.rng")

local floor, sin, cos, pi = math.floor, math.sin, math.cos, math.pi
local FPS = engineConfig.FPS

local Ambient = {}
Ambient.__index = Ambient

Ambient.KINDS = { "fireflies", "spores", "leaves" }

function Ambient.new()
    local c = config.ambient
    local random = rng.mulberry32(c.seed)
    local self = setmetatable({
        w = engineConfig.VW + 2 * c.margin,
        h = engineConfig.VH + 2 * c.margin,
    }, Ambient)
    for _, kind in ipairs(Ambient.KINDS) do
        local list = {}
        for i = 1, c[kind].count do
            list[i] = {
                x = random() * self.w,
                y = random() * self.h,
                a = random() * 2 * pi,
                b = random() * 2 * pi,
                t0 = floor(random() * c.fireflies.blink),
            }
        end
        self[kind] = list
    end
    return self
end

local function wrap(v, origin, size)
    return origin + (v - origin) % size
end

-- Calls fn(x, y, sprite) for every particle of a kind at its world
-- position on this frame; sprite is 1 or 2: a firefly's 2 is lit, a
-- leaf's tells its tilt, spores are always 1.
function Ambient:each(kind, frame, camX, camY, fn)
    local c, m = config.ambient, config.ambient.margin
    local s = frame / FPS
    local ox, oy = camX - m, camY - m
    for _, p in ipairs(self[kind]) do
        local x, y, sprite = p.x, p.y, 1
        if kind == "fireflies" then
            local f = c.fireflies
            x = x + sin(frame * f.speed + p.a) * f.wander
            y = y + sin(frame * f.speed * 1.3 + p.b) * f.wander * 0.6
            sprite = (frame + p.t0) % f.blink < f.lit and 2 or 1
        elseif kind == "spores" then
            local f = c.spores
            y = y - s * f.rise
            x = x + sin(s * 1.1 + p.a) * f.sway
        else
            local f = c.leaves
            local phase = s * 2 + p.a
            y = y + s * f.fall
            x = x + s * f.drift + sin(phase) * f.sway
            sprite = cos(phase) > 0 and 1 or 2
        end
        fn(wrap(x, ox, self.w), wrap(y, oy, self.h), sprite)
    end
end

return Ambient
