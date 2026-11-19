-- Fixed-timestep accumulator. Every mode advances the simulation in equal steps.
--
-- With vsync the measured frame time jitters around the display's frame
-- (16.6 ms +- about 1 ms at 60 Hz). Fed raw, the accumulator then runs 0
-- steps in one frame and 2 in the next, and anything moving stutters. Frame
-- times within `snap` seconds of a whole or half step count as exactly that
-- (60 Hz and 120 Hz displays).
local Timestep = {}
Timestep.__index = Timestep

-- snap: tolerance in seconds (default 0.001); 0 turns snapping off.
function Timestep.new(fps, maxSteps, snap)
    return setmetatable(
        { dt = 1 / fps, acc = 0, maxSteps = maxSteps or 5, snap = snap or 0.001 },
        Timestep
    )
end

local function snapped(self, elapsed)
    local half = self.dt / 2
    local whole = math.floor(elapsed / half + 0.5) * half
    if whole > 0 and math.abs(elapsed - whole) < self.snap then
        return whole
    end
    return elapsed
end

-- Calls step(dt) zero or more times; returns how many steps ran.
-- Elapsed time beyond maxSteps is dropped so a hitch cannot spiral.
function Timestep:advance(elapsed, step)
    self.acc = math.min(self.acc + snapped(self, elapsed), self.dt * self.maxSteps)
    local steps = 0
    while self.acc >= self.dt - 1e-9 do
        self.acc = math.max(0, self.acc - self.dt)
        steps = steps + 1
        step(self.dt)
    end
    return steps
end

return Timestep
