-- Fixed-timestep accumulator. Every mode advances the simulation in equal steps.
local Timestep = {}
Timestep.__index = Timestep

function Timestep.new(fps, maxSteps)
    return setmetatable({ dt = 1 / fps, acc = 0, maxSteps = maxSteps or 5 }, Timestep)
end

-- Calls step(dt) zero or more times; returns how many steps ran.
-- Elapsed time beyond maxSteps is dropped so a hitch cannot spiral.
function Timestep:advance(elapsed, step)
    self.acc = math.min(self.acc + elapsed, self.dt * self.maxSteps)
    local steps = 0
    while self.acc >= self.dt do
        self.acc = self.acc - self.dt
        steps = steps + 1
        step(self.dt)
    end
    return steps
end

return Timestep
