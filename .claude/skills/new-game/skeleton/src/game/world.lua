-- The game's rules (pure, no LÖVE): a title, then a square that moves with
-- the D-pad inside the screen. The first game milestone replaces it.
local engineConfig = require("src.config")
local config = require("src.game.config")

local World = {}
World.__index = World

-- opts.scene = "play" starts past the title (dev opt for scenes and sims).
function World.new(opts)
    local p = config.player
    return setmetatable({
        frame = 0,
        scene = opts.scene == "play" and "play" or "title",
        x = p.startX,
        y = p.startY,
        sound = nil, -- name of the sound this step asks for
    }, World)
end

local function clamp(v, lo, hi)
    return math.max(lo, math.min(hi, v))
end

function World:step(input)
    self.frame = self.frame + 1
    self.sound = nil
    if self.scene == "title" then
        if input:pressed("confirm") then
            self.scene = "play"
            self.sound = "start"
        end
        return
    end
    local p = config.player
    local d = p.speed / engineConfig.FPS
    local dx = (input:down("right") and d or 0) - (input:down("left") and d or 0)
    local dy = (input:down("down") and d or 0) - (input:down("up") and d or 0)
    self.x = clamp(self.x + dx, 0, engineConfig.VW - p.size)
    self.y = clamp(self.y + dy, p.top, engineConfig.VH - p.size)
end

return World
