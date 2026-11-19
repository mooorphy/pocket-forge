-- Per-frame action states (down / pressed / released), fed from any source:
-- keyboard, gamepad, sim timeline or replay. Gameplay reads only this.
local InputState = {}
InputState.__index = InputState

-- names: the game's ordered action names.
function InputState.new(names)
    local self = setmetatable({ names = names, cur = {}, prev = {} }, InputState)
    for _, a in ipairs(names) do
        self.cur[a] = false
        self.prev[a] = false
    end
    return self
end

-- raw: table action -> truthy when held this frame.
function InputState:update(raw)
    for _, a in ipairs(self.names) do
        self.prev[a] = self.cur[a]
        self.cur[a] = raw[a] and true or false
    end
end

function InputState:down(a)
    return self.cur[a]
end

function InputState:pressed(a)
    return self.cur[a] and not self.prev[a]
end

function InputState:released(a)
    return self.prev[a] and not self.cur[a]
end

-- Any action held this frame.
function InputState:any()
    for _, a in ipairs(self.names) do
        if self.cur[a] then
            return true
        end
    end
    return false
end

return InputState
